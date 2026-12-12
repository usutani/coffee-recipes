class Recipe < ApplicationRecord
  has_many :pours, -> { order(:time_seconds, :id) }, dependent: :destroy, inverse_of: :recipe

  accepts_nested_attributes_for :pours,
    allow_destroy: true,
    reject_if: :all_blank_pour?

  validates :name, presence: true, length: { maximum: 80 }
  validates :coffee_grams, presence: true,
    numericality: { greater_than: 0, less_than_or_equal_to: 1_000 }
  validates :water_grams, presence: true,
    numericality: { greater_than: 0, less_than_or_equal_to: 10_000 }
  validates :notes, length: { maximum: 2_000 }
  validate :must_have_at_least_one_pour

  def ratio
    return if coffee_grams.to_f.zero?

    water_grams.to_f / coffee_grams.to_f
  end

  def last_pour_time_seconds
    pours.max_by(&:time_seconds)&.time_seconds || 0
  end

  private

  def all_blank_pour?(attributes)
    # 既存の行は空にされても黙って無視せず、バリデーションエラーにする。
    return false if attributes["id"].present?

    attributes["minutes"].blank? &&
      attributes["seconds"].blank? &&
      attributes["water_grams"].blank?
  end

  def must_have_at_least_one_pour
    active_pours = pours.reject(&:marked_for_destruction?)
    errors.add(:pours, :blank) if active_pours.empty?
  end
end
