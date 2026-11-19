require "test_helper"

class WorkspaceSearchTest < ActionDispatch::IntegrationTest
  setup do
    password = "a secure password"
    @user = User.create!(username: "Search", email: "search@example.com", password: password, password_confirmation: password)
    @other = User.create!(username: "Other", email: "other@example.com", password: password, password_confirmation: password)
    @records = workspace(@user, "Needle")
    workspace(@other, "Needle private")
    post login_path, params: { email: @user.email, password: password }
  end

  def workspace(user, prefix)
    folder = user.folders.create!(name: "#{prefix} folder")
    category = user.categories.create!(name: "#{prefix} category")
    note = user.notes.create!(title: "#{prefix} note", content: "Long-form research", folder: folder, category: category)
    exercise = user.exercises.create!(name: "#{prefix} exercise", muscle_group: "Legs", description: "Strength practice")
    workout = user.workouts.create!(name: "#{prefix} workout", notes: "Training journal", workout_date: Date.current,
      workout_exercises_attributes: [{ exercise: exercise, exercise_order: 1, exercise_sets_attributes: [{ set_number: 1, repetitions: 5, weight: 20 }] }])
    account = user.financial_accounts.create!(name: "#{prefix} account", account_type: "checking", opening_balance: 100)
    transaction_category = user.transaction_categories.create!(name: "#{prefix} finance category")
    transaction = user.financial_transactions.create!(description: "#{prefix} transaction", financial_account: account, transaction_category: transaction_category, amount: 10, transaction_type: "expense", transaction_date: Date.current)
    goal = user.goals.create!(title: "#{prefix} goal", description: "Semester reading", category: "academic", unit: "chapters", starting_value: 0, current_value: 1, target_value: 10)
    { "notes" => note, "folders" => folder, "categories" => category, "exercises" => exercise, "workouts" => workout, "accounts" => account, "transactions" => transaction, "transaction_categories" => transaction_category, "goals" => goal }
  end

  test "global results cover every module, link to owned records, and exclude other users" do
    get search_path, params: { q: "  nEeDlE  ", user_id: @other.id }
    assert_response :success
    assert_select "h1", "Search workspace"
    assert_select "article", count: 9
    assert_select "[role=status]", /9 results/
    assert_select "article a[href=?]", note_path(@records["notes"])
    assert_select "article a[href=?]", edit_folder_path(@records["folders"])
    assert_select "article a[href=?]", edit_category_path(@records["categories"])
    assert_select "article a[href=?]", edit_exercise_path(@records["exercises"])
    assert_select "article a[href=?]", workout_path(@records["workouts"])
    assert_select "article a[href=?]", financial_account_path(@records["accounts"])
    assert_select "article a[href=?]", financial_transaction_path(@records["transactions"])
    assert_select "article a[href=?]", edit_transaction_category_path(@records["transaction_categories"])
    assert_select "article a[href=?]", goal_path(@records["goals"])
    assert_not_includes response.body, "Needle private"
    assert_equal "no-store", response.headers["Cache-Control"]
  end

  test "content type filters and detail text search combine" do
    WorkspaceSearch::TYPES.each_key do |type|
      get search_path, params: { q: "needle", type: type }
      assert_response :success
      assert_select "article", count: 1
      assert_select "option[selected][value=?]", type
      assert_not_includes response.body, "Needle private"
    end
    { "research" => "notes", "JOURNAL" => "workouts", "strength" => "exercises", "checking" => "accounts", "expense" => "transactions", "chapters" => "goals" }.each do |query, type|
      get search_path, params: { q: query }
      assert_select "article", count: 1
      assert_select "article .badge", WorkspaceSearch::TYPES.fetch(type).first
    end
  end

  test "wildcards backslashes and SQL punctuation are literal" do
    ["100%", "100X", "under_score", "underXscore", 'path\folder'].each { |title| @user.notes.create!(title: title) }
    ["%", "_", "\\"].each do |query|
      get search_path, params: { q: query, type: "notes" }
      assert_response :success
      assert_select "article", count: 1
    end
    get search_path, params: { q: "%' OR 1=1 --" }
    assert_response :success
    assert_select "article", count: 0
  end

  test "pagination preserves query and content type and uses a stable order" do
    21.times { |i| @user.notes.create!(title: "Page match #{i}", updated_at: Time.zone.local(2026, 1, 1)) }
    get search_path, params: { q: "Page match", type: "notes" }
    assert_select "article", count: 20
    first_page_links = css_select("article h2 a").map { |a| a["href"] }
    next_link = css_select("nav[aria-label='Search pages'] a").find { |a| a.text == "Next" }["href"]
    get next_link
    assert_select "article", count: 1
    assert_select "input[name=q][value='Page match']"
    assert_select "option[selected][value=notes]"
    assert_select "nav[aria-label='Search pages'] a", "Previous"
    assert_not_includes first_page_links, css_select("article h2 a").first["href"]
  end

  test "blank searches browse own items and invalid inputs give useful errors" do
    get search_path, params: { q: "   " }
    assert_response :success
    assert_select "article", count: 9
    assert_not_includes response.body, "Needle private"
    [{ type: "not-a-type" }, { q: "x" * 201 }].each do |params|
      get search_path, params: params
      assert_response :unprocessable_entity
      assert_select "[role=alert]"
      assert_select "article", count: 0
    end
    get search_path, params: { page: -1, q: "nomatch" }
    assert_response :success
    assert_select "h2", "No results found"
  end

  test "result text and submitted query cannot inject HTML" do
    @user.notes.create!(title: "<script>bad()</script>", content: "<img src=x onerror=bad()>")
    get search_path, params: { q: "<script>" }
    assert_response :success
    assert_select "article", count: 1
    assert_select "script", count: 0
    assert_select "img", count: 0
    assert_includes response.body, "&lt;script&gt;"
    assert_includes response.body, "&lt;img"
  end

  test "search requires login" do
    delete logout_path
    get search_path, params: { q: "Needle" }
    assert_redirected_to login_path
    assert_not_includes response.body, "Needle"
  end

  test "existing note filter bookmarks retain their note-specific behavior" do
    folder = @records.fetch("folders")
    get search_path, params: { q: "needle", folder_id: folder.id }
    assert_redirected_to notes_search_path(q: "needle", folder_id: folder.id)
    follow_redirect!
    assert_response :success
    assert_select "h1", "Search notes"
    assert_select "article", count: 1
    assert_select "article a[href=?]", note_path(@records.fetch("notes"))
  end
end
