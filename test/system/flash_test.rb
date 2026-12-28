require "application_system_test_case"

class FlashTest < ApplicationSystemTestCase
  test "does not show the notice again after going back" do
    visit edit_recipe_path(recipes(:standard))
    click_button "変更を保存"
    assert_text "レシピを更新しました。"

    click_link "＋ 新しいレシピ"
    assert_selector "h1", text: "新しいレシピ"
    page.go_back

    assert_selector "h1", text: "レシピ一覧"
    assert_no_text "レシピを更新しました。"
  end
end
