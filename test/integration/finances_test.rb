require "test_helper"

class FinancesTest < ActionDispatch::IntegrationTest
  setup do
    @password = "a secure password"
    @user = User.create!(username: "Finance", email: "finance@example.com", password: @password, password_confirmation: @password)
    @other = User.create!(username: "Other", email: "other@example.com", password: @password, password_confirmation: @password)
    @account = @user.financial_accounts.create!(name: "Checking", account_type: "checking", opening_balance: "100")
    @category = @user.transaction_categories.create!(name: "Food")
    @secret_account = @other.financial_accounts.create!(name: "Secret account", account_type: "cash")
    @secret_category = @other.transaction_categories.create!(name: "Secret category")
    @secret_transaction = @other.financial_transactions.create!(attributes_for_transaction.merge(financial_account_id: @secret_account.id, transaction_category_id: @secret_category.id, description: "Secret transaction"))
    post login_path, params: { email: @user.email, password: @password }
  end

  def attributes_for_transaction
    { financial_account_id: @account.id, transaction_category_id: @category.id, description: "Lunch", amount: "10.25", transaction_type: "expense", transaction_date: Date.current.iso8601 }
  end

  def create_transaction(**attributes)
    @user.financial_transactions.create!(attributes_for_transaction.merge(attributes))
  end

  test "accounts and categories can be created edited viewed and deleted" do
    get finances_path
    assert_response :success
    assert_equal "no-store", response.headers["Cache-Control"]
    get dashboard_path
    assert_select "a[href=?]", finances_path
    get financial_accounts_path
    assert_response :success
    get new_financial_account_path
    assert_response :success
    assert_difference "@user.financial_accounts.count", 1 do
      post financial_accounts_path, params: { financial_account: { name: "Savings", account_type: "savings", opening_balance: "12.34", user_id: @other.id } }
    end
    account = @user.financial_accounts.find_by!(name: "Savings")
    follow_redirect!
    assert_select "h1", "Savings"
    get edit_financial_account_path(account)
    assert_response :success
    patch financial_account_path(account), params: { financial_account: { name: "Reserve", opening_balance: "20" } }
    assert_redirected_to financial_account_path(account)
    assert_equal BigDecimal("20"), account.reload.current_balance
    get transaction_categories_path
    assert_response :success
    assert_difference "@user.transaction_categories.count", 1 do
      post transaction_categories_path, params: { transaction_category: { name: "Salary", user_id: @other.id } }
    end
    category = @user.transaction_categories.find_by!(name: "Salary")
    get edit_transaction_category_path(category)
    assert_response :success
    patch transaction_category_path(category), params: { transaction_category: { name: "Income" } }
    assert_equal "Income", category.reload.name
    delete transaction_category_path(category)
    assert_not TransactionCategory.exists?(category.id)
    create_transaction(financial_account_id: account.id)
    assert_difference "FinancialTransaction.count", -1 do
      delete financial_account_path(account)
    end
    assert_redirected_to financial_accounts_path
  end

  test "transaction create edit delete updates balance and permits moving between accounts" do
    get new_financial_transaction_path(financial_account_id: @account.id)
    assert_response :success
    assert_select "option[selected][value=?]", @account.id.to_s
    assert_select "option", text: @secret_account.name, count: 0
    assert_select "option", text: @secret_category.name, count: 0
    assert_difference "@user.financial_transactions.count", 1 do
      post financial_transactions_path, params: { financial_transaction: attributes_for_transaction.merge(user_id: @other.id) }
    end
    transaction = @user.financial_transactions.last
    follow_redirect!
    assert_select "h1", "Lunch"
    assert_equal BigDecimal("89.75"), @account.current_balance
    get edit_financial_transaction_path(transaction)
    assert_response :success
    destination = @user.financial_accounts.create!(name: "Cash", account_type: "cash")
    patch financial_transaction_path(transaction), params: { financial_transaction: { amount: "20.50", transaction_type: "income", financial_account_id: destination.id, user_id: @other.id } }
    assert_redirected_to financial_transaction_path(transaction)
    assert_equal @user.id, transaction.reload.user_id
    assert_equal BigDecimal("100"), @account.current_balance
    assert_equal BigDecimal("20.50"), destination.current_balance
    delete financial_transaction_path(transaction)
    assert_redirected_to financial_transactions_path
    assert_equal BigDecimal("0"), destination.current_balance
  end

  test "invalid forms retain drafts and preserve stored records" do
    post financial_accounts_path, params: { financial_account: { name: "", account_type: "checking", opening_balance: "4.00" } }
    assert_response :unprocessable_entity
    assert_select "[role=alert]", /Name/
    assert_select "input[name='financial_account[opening_balance]'][value='4.00']"
    patch financial_account_path(@account), params: { financial_account: { name: "", opening_balance: "10" } }
    assert_response :unprocessable_entity
    assert_equal BigDecimal("100"), @account.reload.opening_balance
    post transaction_categories_path, params: { transaction_category: { name: " Food " } }
    assert_response :unprocessable_entity
    patch transaction_category_path(@category), params: { transaction_category: { name: "" } }
    assert_response :unprocessable_entity
    assert_equal "Food", @category.reload.name
    assert_no_difference "FinancialTransaction.count" do
      post financial_transactions_path, params: { financial_transaction: attributes_for_transaction.merge(amount: "0", description: "Keep draft") }
    end
    assert_response :unprocessable_entity
    assert_select "input[value='Keep draft']"
    transaction = create_transaction
    patch financial_transaction_path(transaction), params: { financial_transaction: { description: "Unsaved", amount: "1.001" } }
    assert_response :unprocessable_entity
    assert_select "input[value='Unsaved']"
    assert_equal "Lunch", transaction.reload.description
    assert_equal BigDecimal("89.75"), @account.current_balance
  end

  test "foreign and nonexistent assignments cannot change balances" do
    [{ financial_account_id: @secret_account.id }, { financial_account_id: -1 }, { transaction_category_id: @secret_category.id }, { transaction_category_id: -1 }].each do |assignment|
      assert_no_difference "FinancialTransaction.count" do
        post financial_transactions_path, params: { financial_transaction: attributes_for_transaction.merge(assignment) }
      end
      assert_response :unprocessable_entity
    end
    transaction = create_transaction
    patch financial_transaction_path(transaction), params: { financial_transaction: { financial_account_id: @secret_account.id } }
    assert_response :unprocessable_entity
    assert_equal @account.id, transaction.reload.financial_account_id
    assert_equal BigDecimal("-10.25"), @secret_account.current_balance
  end

  test "all finance resources and filter ids are owner scoped" do
    [[@secret_account, :financial_account], [@secret_transaction, :financial_transaction], [@secret_category, :transaction_category]].each do |record, type|
      path = public_send("#{type}_path", record)
      edit_path = public_send("edit_#{type}_path", record)
      [:patch, :delete].each do |method|
        assert_raises(ActiveRecord::RecordNotFound) { public_send(method, path, params: { type => { name: "Stolen", description: "Stolen" } }) }
      end
      assert_raises(ActiveRecord::RecordNotFound) { get edit_path }
      assert_raises(ActiveRecord::RecordNotFound) { get path } unless type == :transaction_category
    end
    [{ financial_account_id: @secret_account.id }, { transaction_category_id: @secret_category.id }].each do |filter|
      assert_raises(ActiveRecord::RecordNotFound) { get financial_transactions_path, params: filter }
    end
    assert_raises(ActiveRecord::RecordNotFound) { get new_financial_transaction_path, params: { financial_account_id: @secret_account.id } }
    [finances_path, financial_accounts_path, financial_transactions_path, transaction_categories_path].each do |path|
      get path
      assert_response :success
      assert_not_includes response.body, "Secret"
    end
  end

  test "category and inclusive date filters combine with account filtering" do
    found = create_transaction(transaction_date: "2026-11-01", description: "Boundary")
    create_transaction(transaction_date: "2026-10-31", description: "Before")
    create_transaction(transaction_date: "2026-11-02", description: "After")
    create_transaction(transaction_date: "2026-11-01", transaction_category_id: nil, description: "No category")
    get financial_transactions_path, params: { financial_account_id: @account.id, transaction_category_id: @category.id, from: "2026-11-01", to: "2026-11-01" }
    assert_response :success
    assert_select "tbody tr", count: 1
    assert_select "tbody a[href=?]", financial_transaction_path(found)
    get financial_transactions_path, params: { from: "2026-11-02" }
    assert_select "tbody tr", count: 1
    get financial_transactions_path, params: { to: "2026-10-31" }
    assert_select "tbody tr", count: 1
    get financial_transactions_path, params: { transaction_category_id: @category.id }
    assert_select "tbody tr", count: 3
    get financial_transactions_path
    assert_select "tbody tr", count: 4
    [{ from: "nonsense" }, { to: "2026-02-30" }, { from: "2026-11-02", to: "2026-11-01" }].each do |filter|
      get financial_transactions_path, params: filter
      assert_response :unprocessable_entity
      assert_select "[role=alert]"
      assert_select "tbody tr", count: 0
    end
  end

  test "pagination retains all selected filters" do
    21.times { |i| create_transaction(description: "Expense #{i}", transaction_date: "2026-11-01") }
    get financial_transactions_path, params: { financial_account_id: @account.id, transaction_category_id: @category.id, from: "2026-11-01", to: "2026-11-01" }
    assert_select "tbody tr", count: 20
    next_url = css_select("nav[aria-label='Transaction pages'] a").find { |link| link.text == "Next" }["href"]
    get next_url
    assert_select "tbody tr", count: 1
    assert_select "input[name=from][value='2026-11-01']"
    assert_select "option[selected][value=?]", @category.id.to_s
    assert_select "nav[aria-label='Transaction pages'] a", "Previous"
  end

  test "dashboard sums own balances and only current month income and expenses" do
    create_transaction(amount: "25", transaction_type: "income")
    create_transaction(amount: "10", transaction_type: "expense")
    create_transaction(amount: "2", transaction_date: Date.current.prev_month)
    get finances_path
    assert_response :success
    assert_select ".card", text: /Total balance.*\$113.00/m
    assert_select ".card", text: /Income this month.*\$25.00/m
    assert_select ".card", text: /Expenses this month.*\$10.00/m
    assert_select ".card", text: /Net this month.*\$15.00/m
    delete transaction_category_path(@category)
    assert_nil @user.financial_transactions.first.reload.transaction_category_id
    assert_equal BigDecimal("113"), @account.current_balance
  end

  test "finance text is escaped" do
    @account.update!(name: "<script>bad()</script>")
    @category.update!(name: "<img src=x onerror=bad()>")
    transaction = create_transaction(description: "<script>bad()</script>")
    [finances_path, financial_transactions_path, financial_transaction_path(transaction), financial_account_path(@account), transaction_categories_path].each do |path|
      get path
      assert_response :success
      assert_select "script", count: 0
      assert_select "img", count: 0
      assert_includes response.body, "&lt;"
    end
  end

  test "every finance action requires login" do
    transaction = create_transaction
    delete logout_path
    paths = [[:get, finances_path]]
    [:financial_account, :financial_transaction, :transaction_category].zip([@account, transaction, @category]).each do |type, record|
      collection = public_send("#{type.to_s.pluralize}_path")
      member = public_send("#{type}_path", record)
      paths += [[:get, collection], [:post, collection], [:get, public_send("edit_#{type}_path", record)], [:patch, member], [:delete, member]]
      paths += [[:get, member], [:get, public_send("new_#{type}_path")]] unless type == :transaction_category
    end
    paths.each do |method, path|
      public_send(method, path)
      assert_redirected_to login_path
    end
    assert FinancialTransaction.exists?(transaction.id)
  end
end
