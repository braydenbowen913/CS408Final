class ProfilesController < ApplicationController
  before_action :require_login

  def edit
    @user = current_user
  end

  def update
    @user = current_user
    attributes = params.require(:user).permit(:username, :email, :password, :password_confirmation)
    confirmation_without_password = attributes[:password].blank? && attributes[:password_confirmation].present?
    attributes = attributes.except(:password, :password_confirmation) if attributes[:password].blank? && attributes[:password_confirmation].blank?
    authenticated = @user.authenticate(params[:user][:current_password].to_s)
    @user.assign_attributes(attributes)
    if authenticated && !confirmation_without_password && @user.save
      sign_in(@user)
      redirect_to edit_profile_path, notice: "Account updated.", status: :see_other
    else
      @user.valid?
      @user.errors.add(:password, "must be entered when confirming a new password") if confirmation_without_password
      @user.errors.add(:current_password, "is incorrect") unless authenticated
      render :edit, status: :unprocessable_entity
    end
  end
end
