require "test_helper"

class RecipeTest < ActiveSupport::TestCase
  test "is valid with basic attributes and at least one pour" do
    recipe = recipes(:standard)

    assert recipe.valid?
  end

  test "requires a name" do
    recipe = Recipe.new(name: "", coffee_grams: 12)
    recipe.pours.build(time_seconds: 0, water_grams: 40)

    assert_not recipe.valid?
    assert recipe.errors[:name].any?
  end

  test "requires a positive coffee amount" do
    recipe = Recipe.new(name: "テスト", coffee_grams: 0)
    recipe.pours.build(time_seconds: 0, water_grams: 40)

    assert_not recipe.valid?
    assert recipe.errors[:coffee_grams].any?
  end

  test "requires at least one pour" do
    recipe = Recipe.new(name: "テスト", coffee_grams: 12)

    assert_not recipe.valid?
    assert recipe.errors[:pours].any?
  end

  test "accepts nested pours and composes time from minutes and seconds" do
    recipe = Recipe.new(
      name: "テスト",
      coffee_grams: 12,
      water_grams: 170,
      pours_attributes: {
        "0" => { minutes: "1", seconds: "10", water_grams: "170" }
      }
    )

    assert recipe.save
    pour = recipe.pours.first
    assert_equal 70, pour.time_seconds
    assert_equal 1, pour.minutes.to_i
    assert_equal 10, pour.seconds.to_i
  end

  test "defaults time to zero when only water is entered for a new pour" do
    recipe = Recipe.new(
      name: "テスト",
      coffee_grams: 12,
      water_grams: 40,
      pours_attributes: {
        "0" => { minutes: "", seconds: "", water_grams: "40" }
      }
    )

    assert recipe.save
    assert_equal 0, recipe.pours.first.time_seconds
  end

  test "ignores completely blank nested pour rows" do
    recipe = Recipe.new(
      name: "テスト",
      coffee_grams: 12,
      water_grams: 105,
      pours_attributes: {
        "0" => { minutes: "", seconds: "", water_grams: "" },
        "1" => { minutes: "0", seconds: "30", water_grams: "105" }
      }
    )

    assert recipe.save
    assert_equal 1, recipe.pours.count
    assert_equal 30, recipe.pours.first.time_seconds
  end

  test "does not silently ignore an existing pour whose fields are all cleared" do
    recipe = recipes(:standard)
    pour = pours(:standard_first)

    recipe.update(
      pours_attributes: {
        "0" => { id: pour.id, minutes: "", seconds: "", water_grams: "" }
      }
    )

    assert_not recipe.valid?
    assert recipe.pours.find { |record| record.id == pour.id }.errors[:water_grams].any?
  end

  test "destroys pours marked with _destroy" do
    recipe = recipes(:standard)
    pour = pours(:standard_first)

    recipe.update!(
      pours_attributes: {
        "0" => { id: pour.id, minutes: "0", seconds: "0", water_grams: "40", _destroy: "1" }
      }
    )

    assert_not Pour.exists?(pour.id)
    assert_equal 2, recipe.pours.reload.count
  end

  test "sets the total water from the final pour" do
    recipe = recipes(:standard)
    recipe.water_grams = 999

    assert recipe.valid?
    assert_equal 300.0, recipe.water_grams
  end

  test "sets the total water from the latest pour even when rows are out of order" do
    recipe = Recipe.new(
      name: "テスト",
      coffee_grams: 12,
      water_grams: 999,
      pours_attributes: {
        "0" => { minutes: "0", seconds: "30", water_grams: "100" },
        "1" => { minutes: "0", seconds: "0", water_grams: "40" },
        "2" => { minutes: "1", seconds: "0", water_grams: "200" }
      }
    )

    assert recipe.save
    assert_equal 200.0, recipe.water_grams
    assert_equal 200, recipe.final_pour.water_grams
  end

  test "uses the pour with the latest time as the final pour" do
    recipe = Recipe.new(
      name: "テスト",
      coffee_grams: 12,
      water_grams: 200,
      pours_attributes: {
        "0" => { minutes: "0", seconds: "30", water_grams: "100" },
        "1" => { minutes: "0", seconds: "0", water_grams: "40" },
        "2" => { minutes: "1", seconds: "0", water_grams: "200" }
      }
    )

    assert recipe.valid?
    assert_equal 200, recipe.final_pour.water_grams
  end

  test "recalculates the total water when a pour is moved past the current final pour" do
    recipe = recipes(:standard)
    second_pour = pours(:standard_second)

    recipe.update!(
      pours_attributes: {
        "0" => { id: second_pour.id, minutes: "2", seconds: "0", water_grams: "310" }
      }
    )

    assert_equal 310.0, recipe.water_grams
    assert_equal 120, recipe.final_pour.effective_time_seconds
  end

  test "saves a pour when only its time is changed" do
    recipe = recipes(:standard)
    second_pour = pours(:standard_second)

    recipe.update!(
      pours_attributes: {
        "0" => { id: second_pour.id, minutes: "0", seconds: "45", water_grams: "105.0" }
      }
    )

    assert_equal 45, second_pour.reload.time_seconds
    assert_equal 300.0, recipe.reload.water_grams
  end

  test "keeps the total water in step when only the time moves a pour to the end" do
    recipe = recipes(:standard)
    second_pour = pours(:standard_second)

    recipe.update!(
      pours_attributes: {
        "0" => { id: second_pour.id, minutes: "3", seconds: "0", water_grams: "105.0" }
      }
    )

    recipe.reload
    assert_equal 180, second_pour.reload.time_seconds
    assert_equal second_pour, recipe.final_pour
    assert_equal 105.0, recipe.water_grams
  end

  test "uses a new pour added at the same time as the existing final pour" do
    recipe = recipes(:standard)

    recipe.update!(
      pours_attributes: {
        "0" => { minutes: "1", seconds: "30", water_grams: "350" },
        "1" => { minutes: "1", seconds: "30", water_grams: "400" }
      }
    )

    recipe.reload
    assert_equal 400.0, recipe.water_grams
    assert_equal recipe.pours.last, recipe.final_pour
  end

  test "uses the largest total among pours moved to the same time" do
    recipe = recipes(:standard)
    added_later = recipe.pours.create!(time_seconds: 60, water_grams: 200)

    recipe.reload.update!(
      pours_attributes: {
        "0" => { id: added_later.id, minutes: "1", seconds: "30", water_grams: "200" }
      }
    )

    recipe.reload
    assert_equal 300.0, recipe.water_grams
    assert_equal [ 40, 105, 200, 300 ], recipe.pours.map(&:water_grams)
    assert_equal recipe.pours.last, recipe.final_pour
  end

  test "recalculates the total water when the final pour is destroyed" do
    recipe = recipes(:standard)
    final_pour = pours(:standard_final)

    recipe.update!(
      pours_attributes: {
        "0" => { id: final_pour.id, minutes: "1", seconds: "30", water_grams: "300", _destroy: "1" }
      }
    )

    recipe.reload
    assert_equal 105, recipe.final_pour.water_grams
    assert_equal 105.0, recipe.water_grams
  end

  test "calculates the water to coffee ratio" do
    recipe = recipes(:standard)

    assert_equal 25.0, recipe.ratio
  end

  test "returns the last pour time" do
    recipe = recipes(:standard)

    assert_equal 90, recipe.last_pour_time_seconds
  end
end
