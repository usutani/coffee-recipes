require "application_system_test_case"

class TimerTest < ApplicationSystemTestCase
  test "shows the initial status after going back to a running timer" do
    visit recipe_path(recipes(:standard))
    click_button "開始"
    assert_selector ".timer__status", text: "1投目 40g を投入", wait: 10

    click_link "一覧に戻る"
    assert_selector "h1", text: "レシピ一覧"
    page.go_back

    assert_button "開始"
    assert_selector ".timer__status", text: "開始を押すとスタートします"
  end

  test "shows the latest use on the list after going back from a started timer" do
    recipe = recipes(:standard)
    recipe.pours.first.update!(time_seconds: 1)

    visit recipes_path
    assert_selector ".recipe-card__meta", text: "未使用"
    click_link recipe.name
    click_button "開始"
    assert_selector ".timer__status", text: "1投目 40g を投入", wait: 10
    page.go_back

    assert_selector "h1", text: "レシピ一覧"
    assert_selector ".recipe-card__meta", text: "たった今使用"
  end
end
