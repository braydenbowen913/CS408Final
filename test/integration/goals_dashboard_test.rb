require "test_helper"

class GoalsDashboardTest < ActionDispatch::IntegrationTest
  setup do
    @password = "a secure password"
    @user = User.create!(username: "Goals", email: "goals@example.com", password: @password, password_confirmation: @password)
    @other = User.create!(username: "Other", email: "other@example.com", password: @password, password_confirmation: @password)
    @secret = @other.goals.create!(goal_attributes.merge(title: "Private goal"))
    post login_path, params: { email: @user.email, password: @password }
  end

  def goal_attributes
    { title: "Read books", description: "Keep learning", category: "academic", starting_value: 0, current_value: 2, target_value: 10, unit: "books", deadline: Date.current + 30 }
  end

  test "goal workflow preserves invalid drafts and derives completion" do
    get new_goal_path
    assert_response :success
    assert_difference "@user.goals.count", 1 do
      post goals_path, params: { goal: goal_attributes.merge(user_id: @other.id, completed: true) }
    end
    goal = @user.goals.last
    assert_not goal.completed
    assert_redirected_to goal_path(goal)
    follow_redirect!
    assert_select "[role=progressbar][aria-valuenow='20.0']"
    patch goal_path(goal), params: { goal: { current_value: 10 } }
    assert goal.reload.completed
    patch goal_path(goal), params: { goal: { title: "Draft title", target_value: 0 } }
    assert_response :unprocessable_entity
    assert_select "input[name='goal[title]'][value='Draft title']"
    assert_equal "Read books", goal.reload.title
    assert_no_difference "Goal.count" do
      post goals_path, params: { goal: goal_attributes.merge(title: "") }
    end
    assert_response :unprocessable_entity
    delete goal_path(goal)
    assert_redirected_to goals_path
    assert_not Goal.exists?(goal.id)
  end

  test "goals are private on every member action and creation ignores owner" do
    [[:get, goal_path(@secret)], [:get, edit_goal_path(@secret)], [:patch, goal_path(@secret)], [:delete, goal_path(@secret)]].each do |method, path|
      assert_raises(ActiveRecord::RecordNotFound) { public_send(method, path, params: { goal: { title: "Stolen" } }) }
    end
    get goals_path
    assert_not_includes response.body, "Private goal"
    delete logout_path
    [[:get, goals_path], [:get, new_goal_path], [:post, goals_path], [:get, goal_path(@secret)], [:get, edit_goal_path(@secret)], [:patch, goal_path(@secret)], [:delete, goal_path(@secret)]].each do |method, path|
      public_send(method, path)
      assert_redirected_to login_path
    end
  end

  test "goal text is escaped and lists paginate" do
    goal = @user.goals.create!(goal_attributes.merge(title: "<script>bad()</script>", description: "<img src=x onerror=bad()>", unit: "<script>x</script>"))
    [goals_path, goal_path(goal), dashboard_path].each do |path|
      get path
      assert_response :success
      assert_not_includes response.body, "<script>bad()"
      assert_select "img", count: 0
      assert_includes response.body, "&lt;script&gt;"
    end
    20.times { |i| @user.goals.create!(goal_attributes.merge(title: "Goal #{i}")) }
    get goals_path
    assert_select "article", count: 20
    assert_select "nav[aria-label='Goal pages'] a", "Next"
    get goals_path(page: 2)
    assert_select "article", count: 1
  end

  test "dashboard has empty states and zero filled chart periods" do
    get dashboard_path
    assert_response :success
    assert_select "#fitness-chart"
    assert_select "#finance-chart"
    assert_select "section[aria-labelledby='fitness-chart-heading'] tbody tr", count: 8
    assert_select "section[aria-labelledby='finance-chart-heading'] tbody tr", count: 6
    assert_select "section[aria-labelledby='finance-chart-heading'] tbody td", text: "$0.00", count: 6
    assert_not_includes response.body, "Private goal"
    assert_includes response.body, "Capture your first idea"
  end

  test "dashboard aggregates only own data with correct date boundaries" do
    travel_to Time.zone.local(2026, 11, 15, 12) do
      @user.notes.create!(title: "My recent note")
      @other.notes.create!(title: "Private note")
      @user.goals.create!(goal_attributes.merge(current_value: 10))
      account = @user.financial_accounts.create!(name: "Checking", account_type: "checking", opening_balance: 100)
      other_account = @other.financial_accounts.create!(name: "Private account", account_type: "cash")
      [[@user, account, 25, "income", Date.current], [@user, account, 10, "expense", Date.current], [@user, account, 3, "expense", Date.current.prev_month], [@other, other_account, 999, "expense", Date.current]].each do |user, bank, amount, type, date|
        user.financial_transactions.create!(financial_account: bank, amount: amount, transaction_type: type, transaction_date: date, description: "Entry")
      end
      exercise = @user.exercises.create!(name: "Squat", muscle_group: "Legs")
      [Date.current, Date.current.beginning_of_week, Date.current - 8.weeks, Date.tomorrow].each do |date|
        @user.workouts.create!(name: "My workout", workout_date: date, workout_exercises_attributes: [{ exercise: exercise, exercise_order: 1, exercise_sets_attributes: [{ set_number: 1, repetitions: 5, weight: 20 }] }])
      end
      other_exercise = @other.exercises.create!(name: "Private exercise")
      @other.workouts.create!(name: "Private workout", workout_date: Date.current, workout_exercises_attributes: [{ exercise: other_exercise, exercise_order: 1, exercise_sets_attributes: [{ set_number: 1, repetitions: 5, weight: 20 }] }])
      get dashboard_path
      assert_response :success
      assert_select "section[aria-labelledby='finance-heading']", text: /Total balance.*\$112.00.*Income this month.*\$25.00.*Expenses this month.*\$10.00/m
      assert_select "section[aria-labelledby='goals-heading']", text: /1 of 1 completed/
      assert_select "section[aria-labelledby='fitness-heading']", text: /3 workouts this month/
      assert_select "section[aria-labelledby='fitness-chart-heading'] tbody tr:last-child td", "2"
      assert_select "section[aria-labelledby='finance-chart-heading'] tbody tr:last-child td", "$10.00"
      assert_select "section[aria-labelledby='finance-chart-heading'] tbody tr:nth-last-child(2) td", "$3.00"
      assert_includes response.body, "My recent note"
      assert_not_includes response.body, "Private"
    end
  end
end
