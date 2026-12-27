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
end
