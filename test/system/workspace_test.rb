require "application_system_test_case"

class WorkspaceSystemTest < ApplicationSystemTestCase
  test "registration notes search account editing and logout work in a browser" do
    create_account
    visit new_note_path
    fill_in "Title", with: "Browser research"
    fill_in "Content", with: "A unique browser workflow"
    click_button "Save note"
    assert_text "Note created."
    click_link "Edit note"
    fill_in "Title", with: "Revised browser research"
    click_button "Save note"
    assert_text "Note saved."
    visit search_path
    fill_in "Search text", with: "unique browser workflow"
    select "Notes", from: "Content type"
    click_button "Search"
    click_link "Revised browser research"
    find("summary", text: "Delete this note").click
    click_button "Permanently delete note"
    assert_text "Note deleted."
    visit edit_profile_path
    fill_in "Username", with: "Updated browser user"
    fill_in "Current password", with: "a secure password"
    click_button "Save account"
    assert_text "Account updated."
    click_link "Dashboard", exact: true
    assert_text "Welcome, Updated browser user."
    click_button "Log out"
    assert_current_path root_path
    visit dashboard_path
    assert_current_path login_path
  end

  test "workouts preserve draft rows and finance and goal forms save and delete" do
    create_account
    visit exercises_path
    fill_in "Name", with: "Browser squat"
    click_button "Create Exercise"
    assert_text "Exercise created."
    visit new_workout_path
    fill_in "Name", with: "Browser training"
    select "Browser squat", from: "Exercise", exact: true
    fill_in "Reps", with: 5
    fill_in "Weight (kg)", with: 20
    click_button "Add set"
    assert_selector "input[name$='[repetitions]']", count: 2
    assert_field "Name", with: "Browser training"
    within all("fieldset").first do
      fill_in "Reps", with: 6, match: :first
      find_all("input[name$='[repetitions]']").last.set(8)
      find_all("input[name$='[weight]']").last.set(0)
    end
    click_button "Save workout"
    assert_text "Workout saved."
    assert_text "Browser training"
    click_link "Edit workout"
    fill_in "Name", with: "Updated browser training"
    click_button "Save workout"
    assert_text "Updated browser training"
    find("summary", text: /Delete/).click
    click_button "Permanently delete workout"
    assert_text "Workout deleted."

    visit new_financial_account_path
    fill_in "Name", with: "Browser checking"
    select "Checking", from: "Account type"
    fill_in "Opening balance (USD)", with: 100
    click_button "Save account"
    assert_text "Account created."
    visit new_financial_transaction_path
    fill_in "Description", with: "Browser expense"
    select "Browser checking", from: "Account", exact: true
    fill_in "Amount (USD)", with: "10.25"
    click_button "Save transaction"
    assert_text "Transaction created."
    click_link "Edit transaction"
    fill_in "Amount (USD)", with: "20.25"
    click_button "Save transaction"
    assert_text "Transaction saved."
    find("summary", text: /Delete/).click
    click_button "Permanently delete transaction"
    assert_text "Transaction deleted."

    visit new_goal_path
    fill_in "Title", with: "Browser reading"
    fill_in "Unit (e.g. USD, kg, chapters)", with: "chapters"
    fill_in "Current value", with: 2
    fill_in "Target value", with: 10
    click_button "Save goal"
    assert_text "20.0%"
    click_link "Edit goal"
    fill_in "Current value", with: 10
    click_button "Save goal"
    assert_text "Completed"
    find("summary", text: "Delete goal", exact_text: true).click
    click_button "Permanently delete goal"
    assert_text "Goal deleted."
  end

  test "dashboard charts render and core pages fit a mobile viewport" do
    create_account
    visit dashboard_path
    assert page.evaluate_script("window.innerWidth >= 1200")
    assert_selector "canvas#fitness-chart"
    assert_selector "canvas#finance-chart"
    assert_selector "script[src*='chart']", visible: :all
    assert page.evaluate_script("typeof Chart !== 'undefined' && !!Chart.getChart('fitness-chart') && !!Chart.getChart('finance-chart')")
    FileUtils.mkdir_p Rails.root.join("tmp/screenshots")
    save_screenshot Rails.root.join("tmp/screenshots/checkpoint-7-desktop-dashboard.png")
    page.execute_script("document.getElementById('fitness-chart').scrollIntoView({behavior: 'instant', block: 'center'})")
    save_screenshot Rails.root.join("tmp/screenshots/checkpoint-7-charts.png")
    page.driver.browser.manage.window.resize_to(390, 844)
    [dashboard_path, notes_path, workouts_path, finances_path, goals_path, search_path, edit_profile_path].each do |path|
      visit path
      assert_selector "header nav[aria-label='Main navigation']"
      assert_selector "main#main-content"
      assert_selector "footer"
      assert page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth + 1"), "Horizontal overflow on #{path}"
      save_screenshot Rails.root.join("tmp/screenshots/checkpoint-7-mobile-dashboard.png") if path == dashboard_path
    end
    save_screenshot Rails.root.join("tmp/screenshots/checkpoint-7-mobile-account.png")
  end
end
