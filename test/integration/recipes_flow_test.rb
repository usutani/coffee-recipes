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
    assert_select ".form-errors__list li", text: "お湯の量を入力してください"
    assert_select ".form-errors", text: /Pours/, count: 0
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

  test "records the last brewed time when the timer starts" do
    recipe = recipes(:standard)
    assert_nil recipe.last_brewed_at

    post brew_recipe_path(recipe)

    assert_response :no_content
    assert_not_nil recipe.reload.last_brewed_at
  end

  test "exposes the brew endpoint on the timer" do
    recipe = recipes(:standard)

    get recipe_path(recipe)

    assert_select "section.brew[data-timer-brew-url-value='#{brew_recipe_path(recipe)}']"
  end

  test "orders recipes by the most recent use" do
    standard = recipes(:standard)
    standard.update_column(:last_brewed_at, 2.hours.ago)
    unused = create_recipe("未使用レシピ", created_at: 1.day.ago)

    get recipes_path

    titles = css_select(".recipe-card__title").map { |node| node.text.strip }
    assert_equal [ standard.name, unused.name ], titles
  end

  test "orders a newly created recipe before older ones" do
    standard = recipes(:standard)
    standard.update_column(:last_brewed_at, 2.hours.ago)
    fresh = create_recipe("追加したばかり", created_at: Time.current)

    get recipes_path

    titles = css_select(".recipe-card__title").map { |node| node.text.strip }
    assert_equal [ fresh.name, standard.name ], titles
  end

  test "labels how long ago each recipe was brewed" do
    standard = recipes(:standard)
    standard.update_column(:last_brewed_at, 3.days.ago)
    create_recipe("未使用レシピ")
    create_recipe("いま淹れたレシピ").update_column(:last_brewed_at, Time.current)

    get recipes_path

    labels = css_select(".recipe-card__meta").map { |node| node.text.strip }
    assert_includes labels, "3日前に使用"
    assert_includes labels, "未使用"
    assert_includes labels, "たった今使用"
  end

  private

  def create_recipe(name, created_at: Time.current)
    Recipe.create!(
      name: name,
      coffee_grams: 10,
      created_at: created_at,
      updated_at: created_at,
      pours_attributes: { "0" => { minutes: "0", seconds: "30", water_grams: "100" } }
    )
  end
end
