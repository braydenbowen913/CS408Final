class DashboardController < ApplicationController
  before_action :require_login

  def show
    @notes = current_user.notes.recent_first.limit(5)
    @note_count = current_user.notes.count
    @workouts = current_user.workouts.order(workout_date: :desc, id: :desc).limit(5)
    @goals = current_user.goals.order(completed: :asc, deadline: :asc, id: :desc).limit(4)
    @completed_goals = current_user.goals.where(completed: true).count
    @goal_count = current_user.goals.count
    today = Date.current
    month = today.beginning_of_month
    monthly = current_user.financial_transactions.where(transaction_date: month..month.end_of_month)
    @income = monthly.where(transaction_type: "income").sum(:amount)
    @expenses = monthly.where(transaction_type: "expense").sum(:amount)
    @balance = current_user.financial_accounts.sum(:opening_balance) + current_user.financial_transactions.net_amount
    @monthly_workouts = current_user.workouts.where(workout_date: month..month.end_of_month).count
    weeks = (0...8).map { |i| today.beginning_of_week - (7 - i).weeks }
    counts = current_user.workouts.where(workout_date: weeks.first..today).group(:workout_date).count
    @fitness_chart = weeks.map do |week|
      [week.iso8601, counts.sum { |date, count| (week..[week + 6, today].min).cover?(date) ? count : 0 }]
    end
    months = (0...6).map { |i| month - (5 - i).months }
    spending = current_user.financial_transactions.where(transaction_type: "expense", transaction_date: months.first..month.end_of_month)
                           .group(Arel.sql("DATE_TRUNC('month', transaction_date)::date")).sum(:amount)
    @finance_chart = months.map { |date| [date.strftime("%b %Y"), spending.fetch(date, 0).to_f] }
  end
end
