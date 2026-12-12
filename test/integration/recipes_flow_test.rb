require "test_helper"

class RecipesFlowTest < ActionDispatch::IntegrationTest
  test "shows the recipe list" do
    get recipes_path

    assert_response :success
    assert_select "h1", "レシピ一覧"
    assert_select ".recipe-card", minimum: 1
    assert_select ".recipe-card__title", text: /基本の4:6レシピ/
  end

  test "links the recipe card title to the detail page" do
    get recipes_path

    recipe = recipes(:standard)
    assert_select "a.recipe-card__link[href='#{recipe_path(recipe)}']", text: recipe.name
  end

  test "shows the brew timer and pour schedule for a recipe" do
    recipe = recipes(:standard)

    get recipe_path(recipe)

    assert_response :success
    assert_select "h1", recipe.name
    assert_select "[data-controller='timer'][data-timer-duration-value='90']"
    assert_select ".timer__elapsed", text: "0:00"
    assert_select ".timer__total", text: "/ 1:30"
    assert_select ".timer__tick", count: recipe.pours.count
    assert_select ".pour-schedule__item", count: recipe.pours.count

    tick_angles = css_select(".timer__tick").map do |tick|
      tick["transform"][/rotate\(([-\d.]+)/, 1].to_f % 360
    end
    assert_equal recipe.pours.count, tick_angles.uniq.size, "各投入の区切り線が重ならない"
    assert_select ".pour-schedule__item:first-child .pour-schedule__time", text: "0:00"
    assert_select ".pour-schedule__item:last-child .pour-schedule__time", text: "1:30"
    assert_select ".pour-schedule__item:last-child .pour-schedule__water", text: "300g"
  end

  test "disables the timer when every pour is at zero seconds" do
    recipe = Recipe.create!(
      name: "0秒レシピ",
      coffee_grams: 12,
      pours_attributes: { "0" => { minutes: "0", seconds: "0", water_grams: "40" } }
    )

    get recipe_path(recipe)

    assert_response :success
    assert_select ".timer__button[disabled]"
    assert_select ".timer__note"
    assert_select ".timer__status", text: /すべての投入が0秒/
  end

  test "creates a recipe with variable pours" do
    assert_difference("Recipe.count", 1) do
      assert_difference("Pour.count", 4) do
        post recipes_path, params: {
          recipe: {
            name: "テストレシピ",
            coffee_grams: "12",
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
    assert_equal 300.0, recipe.water_grams
  end

  test "shows the automatically calculated total water on the edit form" do
    get edit_recipe_path(recipes(:standard))

    assert_response :success
    assert_select "[data-nested-form-target='lastPourTotal']", text: "300g"
  end

  test "does not create a recipe without pours" do
    assert_no_difference("Recipe.count") do
      post recipes_path, params: {
        recipe: {
          name: "投数なし",
          coffee_grams: "12",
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
    assert_equal 300.0, recipe.water_grams
    assert_not Pour.exists?(first_pour.id)
    assert_includes recipe.pours.map(&:time_seconds), 40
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
