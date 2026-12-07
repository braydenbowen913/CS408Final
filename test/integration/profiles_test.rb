require "test_helper"

class ProfilesTest < ActionDispatch::IntegrationTest
  setup do
    @password = "a secure password"
    @user = User.create!(username: "Owner", email: "owner@example.com", password: @password, password_confirmation: @password)
    @other = User.create!(username: "Other", email: "other@example.com", password: @password, password_confirmation: @password)
    post login_path, params: { email: @user.email, password: @password }
  end

  test "account settings require login" do
    delete logout_path
    get edit_profile_path
    assert_redirected_to login_path
    patch profile_path, params: { user: { username: "Changed" } }
    assert_redirected_to login_path
  end

  test "profile changes require current password and preserve invalid drafts" do
    patch profile_path, params: { user: { username: "Draft", current_password: "wrong" } }
    assert_response :unprocessable_entity
    assert_select "input[name='user[username]'][value=Draft]"
    assert_select "[role=alert]", /Current password/
    assert_equal "Owner", @user.reload.username
    patch profile_path, params: { user: { email: @other.email, current_password: @password } }
    assert_response :unprocessable_entity
    assert_equal "owner@example.com", @user.reload.email
  end

  test "valid profile changes update only the signed in user and retain password" do
    digest = @user.password_digest
    patch profile_path, params: { user: { id: @other.id, username: " Updated ", email: " NEW@EXAMPLE.COM ", password: "", password_confirmation: "", current_password: @password } }
    assert_redirected_to edit_profile_path
    assert_equal "Updated", @user.reload.username
    assert_equal "new@example.com", @user.email
    assert_equal digest, @user.password_digest
    assert_equal "Other", @other.reload.username
    get dashboard_path
    assert_select "h1", "Welcome, Updated."
    get edit_profile_path
    assert_select "a[aria-current=page]", "Account"
    assert_equal "no-store", response.headers["Cache-Control"]
  end

  test "password change requires confirmation and supports login with new password" do
    patch profile_path, params: { user: { current_password: @password, password: "", password_confirmation: "confirmation only" } }
    assert_response :unprocessable_entity
    assert @user.reload.authenticate(@password)
    patch profile_path, params: { user: { current_password: @password, password: "a different secure password", password_confirmation: "wrong" } }
    assert_response :unprocessable_entity
    assert @user.reload.authenticate(@password)
    patch profile_path, params: { user: { current_password: @password, password: "a different secure password", password_confirmation: "a different secure password" } }
    assert_redirected_to edit_profile_path
    assert @user.reload.authenticate("a different secure password")
    delete logout_path
    post login_path, params: { email: @user.email, password: @password }
    assert_response :unprocessable_entity
    post login_path, params: { email: @user.email, password: "a different secure password" }
    assert_redirected_to dashboard_path
  end
end
