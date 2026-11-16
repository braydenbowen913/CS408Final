require "test_helper"

class GoalTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(username: "Goals", email: "goals@example.com", password: "a secure password", password_confirmation: "a secure password")
    @goal = @user.goals.new(title: "Read", category: "academic", starting_value: 10, current_value: 15, target_value: 20, unit: "chapters")
  end

  test "progress handles both directions, bounds, completion and reopening" do
    assert_equal 50, @goal.progress_percentage
    @goal.update!(starting_value: 0, current_value: "999.99", target_value: 1000)
    assert_equal 99.9, @goal.progress_percentage
    assert_not @goal.completed
    @goal.assign_attributes(starting_value: 10, current_value: 15, target_value: 20)
    @goal.update!(current_value: 25)
    assert_equal 100, @goal.progress_percentage
    assert @goal.completed
    @goal.update!(current_value: 5)
    assert_equal 0, @goal.progress_percentage
    assert_not @goal.completed
    @goal.update!(starting_value: 100, current_value: 90, target_value: 80)
    assert_equal 50, @goal.progress_percentage
    @goal.update!(current_value: 75)
    assert @goal.completed
    @goal.update!(current_value: 110, deadline: Date.yesterday)
    assert_equal "Overdue", @goal.status
    @goal.update!(deadline: Date.current)
    assert_equal "In progress", @goal.status
  end

  test "invalid values are rejected without silently rounding" do
    [{ title: " " }, { unit: " " }, { category: "unknown" }, { target_value: 10 }, { current_value: "bad" }, { current_value: "NaN" }, { current_value: "Infinity" }, { current_value: "1.001" }, { starting_value: nil }, { target_value: 1_000_000_000_000 }, { deadline: "2026-02-30" }].each do |values|
      goal = @user.goals.new(@goal.attributes.except("id", "created_at", "updated_at").merge(values.stringify_keys))
      assert_not goal.valid?, values.inspect
    end
  end

  test "deleting owner removes goals" do
    @goal.save!
    assert_difference "Goal.count", -1 do
      @user.destroy!
    end
  end
end
