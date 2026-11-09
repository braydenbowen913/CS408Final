require "test_helper"

class FinanceTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(username: "Finance", email: "finance@example.com", password: "a secure password", password_confirmation: "a secure password")
    @other = User.create!(username: "Other", email: "other@example.com", password: "a secure password", password_confirmation: "a secure password")
    @account = @user.financial_accounts.create!(name: "Checking", account_type: "checking", opening_balance: "100.10")
    @category = @user.transaction_categories.create!(name: "Food")
  end

  def record(**attributes)
    @user.financial_transactions.create!({ financial_account: @account, description: "Purchase", amount: "10.25", transaction_type: "expense", transaction_date: Date.current, transaction_category: @category }.merge(attributes))
  end

  test "balances follow income expense edits reassignment deletion and opening balance changes" do
    expense = record
    income = record(amount: "20.30", transaction_type: "income")
    assert_equal BigDecimal("110.15"), @account.current_balance
    expense.update!(amount: "11.15")
    assert_equal BigDecimal("109.25"), @account.current_balance
    income.update!(transaction_type: "expense")
    assert_equal BigDecimal("68.65"), @account.current_balance
    destination = @user.financial_accounts.create!(name: "Cash", account_type: "cash", opening_balance: "-5.00")
    expense.update!(financial_account: destination)
    assert_equal BigDecimal("79.80"), @account.current_balance
    assert_equal BigDecimal("-16.15"), destination.current_balance
    expense.destroy!
    assert_equal BigDecimal("-5.00"), destination.current_balance
    @account.update!(opening_balance: "200")
    assert_equal BigDecimal("179.70"), @account.current_balance
  end

  test "money and required fields are validated before rounding" do
    %w[0 -1 abc 1.001 10000000000].each do |amount|
      assert_not @user.financial_transactions.new(financial_account: @account, description: "Test", amount: amount, transaction_type: "expense", transaction_date: Date.current).valid?, amount
    end
    transaction = record
    [:description, :amount, :transaction_date, :transaction_type, :financial_account].each do |attribute|
      invalid = transaction.dup
      invalid.public_send("#{attribute}=", nil)
      assert_not invalid.valid?, attribute.to_s
    end
    transaction.transaction_type = "transfer"
    assert_not transaction.valid?
    transaction.transaction_date = "2026-02-30"
    assert_not transaction.valid?
    %w[abc 0.001 10000000000 -10000000000].each do |amount|
      @account.opening_balance = amount
      assert_not @account.valid?, amount
    end
  end

  test "account and category names are normalized unique per user and required" do
    assert_not @user.financial_accounts.new(name: " Checking ", account_type: "checking", opening_balance: 0).valid?
    assert @other.financial_accounts.new(name: "Checking", account_type: "checking", opening_balance: 0).valid?
    assert_not @user.financial_accounts.new(name: "Bad", account_type: "unknown", opening_balance: 0).valid?
    assert_not @user.financial_accounts.new(name: " ", account_type: "cash").valid?
    assert_not @user.transaction_categories.new(name: " Food ").valid?
    assert @other.transaction_categories.new(name: "Food").valid?
    assert_not @user.transaction_categories.new(name: " ").valid?
  end

  test "foreign account and category assignments are rejected" do
    other_account = @other.financial_accounts.create!(name: "Private", account_type: "cash")
    other_category = @other.transaction_categories.create!(name: "Private")
    transaction = record
    transaction.financial_account = other_account
    assert_not transaction.valid?
    transaction.financial_account = @account
    transaction.transaction_category = other_category
    assert_not transaction.valid?
    transaction.transaction_category_id = -1
    assert_not transaction.valid?
  end

  test "category deletion preserves transactions and account deletion removes them" do
    transaction = record
    @category.destroy!
    assert_nil transaction.reload.transaction_category_id
    assert_equal BigDecimal("89.85"), @account.current_balance
    assert_difference "FinancialTransaction.count", -1 do
      @account.destroy!
    end
  end

  test "user deletion removes owned finance records without affecting other users" do
    record
    other_account = @other.financial_accounts.create!(name: "Private", account_type: "cash")
    @user.destroy!
    assert_not FinancialAccount.exists?(@account.id)
    assert_not TransactionCategory.exists?(@category.id)
    assert_equal 0, FinancialTransaction.count
    assert FinancialAccount.exists?(other_account.id)
  end
end
