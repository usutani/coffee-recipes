require "application_system_test_case"

class LayoutTest < ApplicationSystemTestCase
  test "wraps a long name and a long URL instead of scrolling sideways" do
    recipe = recipes(:standard)
    recipe.update!(name: "A" * 80, notes: "https://example.com/#{"a" * 110}")

    page.current_window.resize_to(500, 900)

    [ recipes_path, recipe_path(recipe) ].each do |path|
      visit path
      assert_text recipe.name
      assert_operator page.evaluate_script("document.documentElement.scrollWidth"), :<=,
        page.evaluate_script("document.documentElement.clientWidth"), path
    end
  end
end
