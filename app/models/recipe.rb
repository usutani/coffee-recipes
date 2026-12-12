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
  validate :water_grams_must_match_final_pour

  def ratio
    return if coffee_grams.to_f.zero?

    water_grams.to_f / coffee_grams.to_f
  end

  def final_pour
    active_pours.sort_by { |pour| [ pour.time_seconds.to_i, pour.id.to_i ] }.last
  end

  def last_pour_time_seconds
    final_pour&.time_seconds || 0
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

  def water_grams_must_match_final_pour
    return if water_grams.blank?

    pour = final_pour
    return if pour.nil? || pour.water_grams.blank?
    return if water_grams == pour.water_grams

    errors.add(:water_grams, :must_match_final_pour, grams: format("%g", pour.water_grams))
  end
end
