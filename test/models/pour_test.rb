require "test_helper"

class PourTest < ActiveSupport::TestCase
  test "is valid with time and water" do
    pour = pours(:standard_first)

    assert pour.valid?
  end

  test "requires water grams" do
    pour = Pour.new(recipe: recipes(:standard), time_seconds: 0, water_grams: nil)

    assert_not pour.valid?
    assert pour.errors[:water_grams].any?
  end

  test "accepts zero seconds as a valid time" do
    pour = Pour.new(recipe: recipes(:standard), time_seconds: 0, water_grams: 40)

    assert pour.valid?
  end

  test "composes time_seconds from minutes and seconds" do
    pour = Pour.new(recipe: recipes(:standard), minutes: "2", seconds: "5", water_grams: 300)

    assert pour.valid?
    assert_equal 125, pour.time_seconds
  end

  test "returns the pending time from minutes and seconds before validation" do
    pour = Pour.new(recipe: recipes(:standard), minutes: "2", seconds: "5", water_grams: 300)

    assert_equal 125, pour.effective_time_seconds
  end

  test "falls back to time_seconds when minutes and seconds are not entered" do
    pour = pours(:standard_second)

    assert_equal 30, pour.effective_time_seconds
  end
end
