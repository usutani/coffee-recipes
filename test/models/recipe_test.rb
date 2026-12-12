require "test_helper"

class RecipeTest < ActiveSupport::TestCase
  test "is valid with basic attributes and at least one pour" do
    recipe = recipes(:standard)

    assert recipe.valid?
  end

  test "requires a name" do
    recipe = Recipe.new(name: "", coffee_grams: 12, water_grams: 300)
    recipe.pours.build(time_seconds: 0, water_grams: 40)

    assert_not recipe.valid?
    assert recipe.errors[:name].any?
  end

  test "requires positive coffee and water amounts" do
    recipe = Recipe.new(name: "テスト", coffee_grams: 0, water_grams: 0)
    recipe.pours.build(time_seconds: 0, water_grams: 40)

    assert_not recipe.valid?
    assert recipe.errors[:coffee_grams].any?
    assert recipe.errors[:water_grams].any?
  end

  test "requires at least one pour" do
    recipe = Recipe.new(name: "テスト", coffee_grams: 12, water_grams: 300)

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

  test "requires the total water to match the final pour" do
    recipe = recipes(:standard)
    recipe.water_grams = 320

    assert_not recipe.valid?
    assert_match "最終投入の累計（300g）", recipe.errors.full_messages_for(:water_grams).to_sentence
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

  test "ignores a destroyed final pour when checking the total" do
    recipe = recipes(:standard)
    final_pour = pours(:standard_final)

    recipe.update!(
      water_grams: 105,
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
