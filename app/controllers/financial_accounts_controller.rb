class FinancialAccountsController < ApplicationController
  before_action :require_login
  before_action :set_account, only: [:show, :edit, :update, :destroy]

  def index
    @accounts = current_user.financial_accounts.order(:name)
  end

  def show
    @transactions = @account.financial_transactions.includes(:transaction_category).recent_first.limit(20)
  end

  def new
    @account = current_user.financial_accounts.new(opening_balance: 0)
  end

  def create
    @account = current_user.financial_accounts.new(account_params)
    if @account.save
      redirect_to @account, notice: "Account created.", status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @account.update(account_params)
      redirect_to @account, notice: "Account saved.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @account.destroy!
    redirect_to financial_accounts_path, notice: "Account and its transactions deleted.", status: :see_other
  end

  private

  def set_account
    @account = current_user.financial_accounts.find(params[:id])
  end

  def account_params
    params.require(:financial_account).permit(:name, :account_type, :opening_balance)
  end
end
