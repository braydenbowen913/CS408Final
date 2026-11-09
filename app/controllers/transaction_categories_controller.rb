class TransactionCategoriesController < ApplicationController
  before_action :require_login
  before_action :set_category, only: [:edit, :update, :destroy]

  def index
    @categories = current_user.transaction_categories.order(:name)
    @category = current_user.transaction_categories.new
  end

  def create
    @category = current_user.transaction_categories.new(category_params)
    if @category.save
      redirect_to transaction_categories_path, notice: "Category created.", status: :see_other
    else
      @categories = current_user.transaction_categories.order(:name)
      render :index, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @category.update(category_params)
      redirect_to transaction_categories_path, notice: "Category saved.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @category.destroy!
    redirect_to transaction_categories_path, notice: "Category deleted. Its transactions have been kept.", status: :see_other
  end

  private

  def set_category
    @category = current_user.transaction_categories.find(params[:id])
  end

  def category_params
    params.require(:transaction_category).permit(:name)
  end
end
