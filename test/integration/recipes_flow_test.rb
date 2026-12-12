require "test_helper"

class RecipesFlowTest < ActionDispatch::IntegrationTest
  test "shows the recipe list" do
    get recipes_path

    assert_response :success
    assert_select "h1", "レシピ一覧"
    assert_select ".recipe-card", minimum: 1
    assert_select ".recipe-card__title", text: /基本の4:6レシピ/
  end

  test "creates a recipe with variable pours" do
    assert_difference("Recipe.count", 1) do
      assert_difference("Pour.count", 4) do
        post recipes_path, params: {
          recipe: {
            name: "テストレシピ",
            coffee_grams: "12",
            water_grams: "300",
            notes: "テスト用のメモ",
            pours_attributes: {
              "0" => { minutes: "0", seconds: "0", water_grams: "40" },
              "1" => { minutes: "0", seconds: "30", water_grams: "105" },
              "2" => { minutes: "1", seconds: "10", water_grams: "170" },
              "3" => { minutes: "1", seconds: "30", water_grams: "300" }
            }
          }
        }
      end
    end

    assert_redirected_to recipes_path
    follow_redirect!
    assert_match "レシピを登録しました", response.body

    recipe = Recipe.find_by!(name: "テストレシピ")
    assert_equal [ 0, 30, 70, 90 ], recipe.pours.map(&:time_seconds)
    assert_equal [ 40.0, 105.0, 170.0, 300.0 ], recipe.pours.map(&:water_grams)
  end

  test "shows the final pour total as a hint on the edit form" do
    get edit_recipe_path(recipes(:standard))

    assert_response :success
    assert_select "[data-nested-form-target='lastPourTotal']", text: "300g"
  end

  test "does not create a recipe when the total water does not match the final pour" do
    assert_no_difference("Recipe.count") do
      post recipes_path, params: {
        recipe: {
          name: "不一致レシピ",
          coffee_grams: "12",
          water_grams: "300",
          pours_attributes: {
            "0" => { minutes: "0", seconds: "0", water_grams: "40" },
            "1" => { minutes: "1", seconds: "30", water_grams: "170" }
          }
        }
      }
    end

    assert_response :unprocessable_entity
    assert_select ".form-error", text: /最終投入の累計（170g）/
  end

  test "does not create a recipe without pours" do
    assert_no_difference("Recipe.count") do
      post recipes_path, params: {
        recipe: {
          name: "投数なし",
          coffee_grams: "12",
          water_grams: "300",
          pours_attributes: {
            "0" => { minutes: "", seconds: "", water_grams: "" }
          }
        }
      }
    end

    assert_response :unprocessable_entity
    assert_select ".form-errors"
  end

  test "shows an error on the pour row when its water amount is missing" do
    recipe = recipes(:standard)
    first_pour = pours(:standard_first)

    patch recipe_path(recipe), params: {
      recipe: {
        name: recipe.name,
        coffee_grams: "12",
        water_grams: "300",
        pours_attributes: {
          "0" => { id: first_pour.id, minutes: "0", seconds: "0", water_grams: "" }
        }
      }
    }

    assert_response :unprocessable_entity
    assert_select ".pour-row__error", minimum: 1
    assert_select ".form-errors"
  end

  test "updates a recipe and its pours" do
    recipe = recipes(:standard)
    first_pour = pours(:standard_first)

    patch recipe_path(recipe), params: {
      recipe: {
        name: "更新後のレシピ",
        coffee_grams: "14",
        water_grams: "300",
        notes: "更新しました",
        pours_attributes: {
          "0" => { id: first_pour.id, minutes: "0", seconds: "0", water_grams: "40", _destroy: "1" },
          "1" => { minutes: "0", seconds: "40", water_grams: "120" }
        }
      }
    }

    assert_redirected_to recipes_path
    recipe.reload
    assert_equal "更新後のレシピ", recipe.name
    assert_equal 14.0, recipe.coffee_grams
    assert_not Pour.exists?(first_pour.id)
    assert_includes recipe.pours.map(&:time_seconds), 40
  end

  test "does not update a recipe when the total water does not match the final pour" do
    recipe = recipes(:standard)

    patch recipe_path(recipe), params: {
      recipe: {
        name: recipe.name,
        coffee_grams: "12",
        water_grams: "320",
        pours_attributes: {
          "0" => { id: pours(:standard_second).id, minutes: "0", seconds: "30", water_grams: "105" }
        }
      }
    }

    assert_response :unprocessable_entity
    assert_select ".form-error", text: /最終投入の累計（300g）/
    assert_equal 300.0, recipe.reload.water_grams
  end

  test "destroys a recipe and its pours" do
    recipe = recipes(:standard)
    pour_count = recipe.pours.count

    assert_difference("Recipe.count", -1) do
      assert_difference("Pour.count", -pour_count) do
        delete recipe_path(recipe)
      end
    end

    assert_redirected_to recipes_path
  end
end
