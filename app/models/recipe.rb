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
