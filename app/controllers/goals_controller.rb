class GoalsController < ApplicationController
  before_action :require_login
  before_action :set_goal, only: [:show, :edit, :update, :destroy]

  def index
    @page = [params[:page].to_i, 1].max
    goals = current_user.goals.order(completed: :asc, deadline: :asc, id: :desc)
    @total = goals.count
    @goals = goals.limit(20).offset((@page - 1) * 20)
  end

  def new
    @goal = current_user.goals.new(category: "personal", starting_value: 0, current_value: 0)
  end

  def create
    @goal = current_user.goals.new(goal_params)
    if @goal.save
      redirect_to @goal, notice: "Goal created.", status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show; end
  def edit; end

  def update
    if @goal.update(goal_params)
      redirect_to @goal, notice: "Goal saved.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @goal.destroy!
    redirect_to goals_path, notice: "Goal deleted.", status: :see_other
  end

  private

  def set_goal
    @goal = current_user.goals.find(params[:id])
  end

  def goal_params
    params.require(:goal).permit(:title, :description, :category, :starting_value, :current_value, :target_value, :unit, :deadline)
  end
end
