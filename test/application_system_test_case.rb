require "test_helper"
require "capybara/selenium/driver"

# Capybara 3.40.0 はテスト後の片付けで origin に "*" を渡すが、新しい Chrome は
# これを不正な URL として拒否する。その場合は Cookie の削除だけで済ませる。
# Capybara 側で直ったら、このモジュールは削除する。
module ChromeResetWorkaround
  def reset!
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    delete_all_cookies
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetWorkaround)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1280, 900 ]
end
