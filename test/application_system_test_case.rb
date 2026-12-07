require "test_helper"
require "capybara/rails"
require "selenium-webdriver"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1000] do |options|
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--window-size=1400,1000")
    options.binary = ENV["CHROME_BIN"] if ENV["CHROME_BIN"].present?
  end

  setup do
    @previous_forgery_protection = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    page.driver.browser.manage.window.resize_to(1400, 1000)
  end

  # A fresh browser per test fully isolates cookies/storage and avoids relying
  # on Capybara 3's wildcard CDP storage reset, rejected by newer Chrome builds.
  def after_teardown
    Capybara.current_session.driver.quit
  ensure
    ActionController::Base.allow_forgery_protection = @previous_forgery_protection
    super
  end

  def create_account
    visit signup_path
    fill_in "Username", with: "Browser user"
    fill_in "Email", with: "browser@example.com"
    fill_in "Password", with: "a secure password", exact: true
    fill_in "Confirm password", with: "a secure password"
    click_button "Create account"
    assert_text "Welcome, Browser user."
  end
end
