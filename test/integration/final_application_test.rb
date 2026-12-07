require "test_helper"

class FinalApplicationTest < ActionDispatch::IntegrationTest
  test "shared navigation layout and styling cover more than seven distinct pages" do
    user = User.create!(username: "Final check", email: "final@example.com", password: "a secure password", password_confirmation: "a secure password")
    post login_path, params: { email: user.email, password: "a secure password" }
    paths = [root_path, dashboard_path, notes_path, workouts_path, exercises_path, finances_path,
             financial_accounts_path, financial_transactions_path, transaction_categories_path,
             goals_path, search_path, folders_path, categories_path, edit_profile_path]
    paths.each do |path|
      get path
      assert_response :success
      assert_select "header nav[aria-label='Main navigation']", count: 1
      assert_select "main#main-content", count: 1
      assert_select "footer", count: 1
      assert_select "link[rel=stylesheet][href*='bootstrap']", count: 1
      assert_select "title", /Personal workspace/
      assert_select "h1", count: 1
      assert_select "a[href=?]", edit_profile_path
    end
  end
end
