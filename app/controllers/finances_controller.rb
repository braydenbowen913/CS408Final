class FinancesController < ApplicationController
  before_action :require_login

  def show
    @accounts = current_user.financial_accounts.order(:name)
    @balance = @accounts.sum(:opening_balance) + current_user.financial_transactions.net_amount
    month = Date.current.beginning_of_month
    monthly = current_user.financial_transactions.where(transaction_date: month..month.end_of_month)
    @income = monthly.where(transaction_type: "income").sum(:amount)
    @expenses = monthly.where(transaction_type: "expense").sum(:amount)
    @transactions = current_user.financial_transactions.includes(:financial_account, :transaction_category).recent_first.limit(5)
  end
end
