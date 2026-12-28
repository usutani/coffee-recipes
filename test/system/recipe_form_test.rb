require "application_system_test_case"

class RecipeFormTest < ApplicationSystemTestCase
  test "saves after removing a new pour row with an invalid value" do
    visit new_recipe_path
    fill_in "レシピ名", with: "削除した行のあるレシピ"
    fill_in "コーヒー粉の量", with: "12"
    fill_in_pour all(".pour-row").last, seconds: "0", water: "40"

    click_button "＋ 投数を追加"
    fill_in_pour all(".pour-row").last, seconds: "90", water: "40.55"
    all(".pour-row").last.click_button "削除"
    click_button "レシピを登録"

    assert_text "レシピを登録しました。"
    assert_equal [ 0 ], Recipe.find_by!(name: "削除した行のあるレシピ").pours.map(&:time_seconds)
  end

  test "deletes a saved pour after typing an invalid value into it" do
    recipe = recipes(:standard)

    visit edit_recipe_path(recipe)
    fill_in_pour all(".pour-row").last, seconds: "90", water: "300"
    all(".pour-row").last.click_button "削除"
    click_button "変更を保存"

    assert_text "レシピを更新しました。"
    assert_equal [ 0, 30 ], recipe.pours.reload.map(&:time_seconds)
  end

  test "saves the total water shown on screen when an existing pour moves to the final time" do
    recipe = recipes(:standard)
    recipe.pours.create!(time_seconds: 60, water_grams: 200)

    visit edit_recipe_path(recipe)
    fill_in_pour all(".pour-row")[2], seconds: "30", water: "200"
    assert_selector "output", text: "300g"
    click_button "変更を保存"

    assert_text "レシピを更新しました。"
    assert_equal 300, recipe.reload.water_grams
  end

  private

  def fill_in_pour(row, seconds:, water:)
    row.fill_in "経過時間の秒", with: seconds
    row.fill_in "お湯の量（グラム）", with: water
  end
end
