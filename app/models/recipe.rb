class Recipe < ApplicationRecord
  has_many :pours, -> { order(:time_seconds, :id) }, dependent: :destroy, inverse_of: :recipe

  # 最近ドリップしたレシピを先頭にする。未使用のレシピは作成日時を基準にするため、
  # 追加したばかりのレシピが一覧の末尾に埋もれない。
  scope :recently_used_first, -> {
    order(Arel.sql("COALESCE(last_brewed_at, created_at) DESC"), id: :desc)
  }

  accepts_nested_attributes_for :pours,
    allow_destroy: true,
    reject_if: :all_blank_pour?

  # お湯の総量は入力させず、最終投入の累計から自動計算する。
  before_validation :set_water_grams_from_final_pour

  # ブラウザは改行を1文字と数えるが、送信時は CRLF の2文字にする。文字数の上限を画面とそろえる。
  normalizes :notes, with: ->(notes) { notes.gsub("\r\n", "\n") }

  validates :name, presence: true, length: { maximum: 80 }
  validates :coffee_grams, presence: true,
    numericality: { greater_than: 0, less_than_or_equal_to: 1_000 }
  validates :notes, length: { maximum: 2_000 }
  validate :must_have_at_least_one_pour

  def ratio
    return if coffee_grams.to_f.zero?

    water_grams.to_f / coffee_grams.to_f
  end

  def final_pour
    # 同じ時刻なら、保存後の並び（id 順）で後ろになる投入を選ぶ。
    # 未保存の投入はまだ id がないため、既存の投入より後ろ、入力順とみなす。
    active_pours.each_with_index.max_by { |pour, index|
      [ pour.effective_time_seconds, pour.id || Float::INFINITY, index ]
    }&.first
  end

  def last_pour_time_seconds
    final_pour&.effective_time_seconds || 0
  end

  # 編集画面を開いた後にほかの操作で削除された投入が、フォームの内容に含まれているか。
  def stale_pours?(rows)
    rows.any? { |row| row["id"].present? && pour_ids.exclude?(row["id"].to_i) }
  end

  # 投入をフォームの内容で置き換える（保存はしない）。同じ時刻の投入は並び順で最終投入が
  # 決まるため、残っている投入も含めてすべて作り直し、画面の順番を保つ。
  def replace_pours_with(rows)
    pours.each(&:mark_for_destruction)

    rows.each do |row|
      next if ActiveModel::Type::Boolean.new.cast(row["_destroy"])

      pours.build(row.except("id", "_destroy"))
    end
  end

  private

  def active_pours
    pours.reject(&:marked_for_destruction?)
  end

  def all_blank_pour?(attributes)
    # 既存の行は空にされても黙って無視せず、バリデーションエラーにする。
    return false if attributes["id"].present?

    attributes["minutes"].blank? &&
      attributes["seconds"].blank? &&
      attributes["water_grams"].blank?
  end

  def must_have_at_least_one_pour
    errors.add(:pours, :blank) if active_pours.empty?
  end

  def set_water_grams_from_final_pour
    self.water_grams = final_pour&.water_grams
  end
end
