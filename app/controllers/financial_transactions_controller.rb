class FinancialTransactionsController < ApplicationController
  before_action :require_login
  before_action :set_transaction, only: [:show, :edit, :update, :destroy]
  before_action :load_choices, only: [:index, :new, :create, :edit, :update]

  def index
    @transactions = current_user.financial_transactions.includes(:financial_account, :transaction_category)
    if params[:financial_account_id].present?
      @account = current_user.financial_accounts.find(params[:financial_account_id])
      @transactions = @transactions.where(financial_account: @account)
    end
    if params[:transaction_category_id].present?
      @category = current_user.transaction_categories.find(params[:transaction_category_id])
      @transactions = @transactions.where(transaction_category: @category)
    end
    @from = parse_date(:from)
    @to = parse_date(:to)
    @filter_error = "Start date must be on or before end date." if @from && @to && @from > @to
    @transactions = @transactions.where("transaction_date >= ?", @from) if @from
    @transactions = @transactions.where("transaction_date <= ?", @to) if @to
    @transactions = @transactions.none if @filter_error
    @total = @transactions.count
    @page = [params[:page].to_i, 1].max
    @transactions = @transactions.recent_first.limit(20).offset((@page - 1) * 20)
    render :index, status: @filter_error ? :unprocessable_entity : :ok
  end

  def show
  end

  def new
    @transaction = current_user.financial_transactions.new(transaction_date: Date.current, transaction_type: "expense")
    @transaction.financial_account = current_user.financial_accounts.find(params[:financial_account_id]) if params[:financial_account_id].present?
  end

  def create
    @transaction = current_user.financial_transactions.new(transaction_params)
    if @transaction.save
      redirect_to financial_transaction_path(@transaction), notice: "Transaction created.", status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @transaction.update(transaction_params)
      redirect_to financial_transaction_path(@transaction), notice: "Transaction saved.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @transaction.destroy!
    redirect_to financial_transactions_path, notice: "Transaction deleted.", status: :see_other
  end

  private

  def set_transaction
    @transaction = current_user.financial_transactions.find(params[:id])
  end

  def load_choices
    @accounts = current_user.financial_accounts.order(:name)
    @categories = current_user.transaction_categories.order(:name)
  end

  def parse_date(key)
    return if params[key].blank?
    Date.iso8601(params[key])
  rescue Date::Error, TypeError
    @filter_error = "Enter valid dates in YYYY-MM-DD format."
    nil
  end

  def transaction_params
    params.require(:financial_transaction).permit(:description, :amount, :transaction_type, :transaction_date, :financial_account_id, :transaction_category_id)
  end
end
