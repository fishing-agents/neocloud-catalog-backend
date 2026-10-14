# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
require "test_helper"

class Account::InstallsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = create(:onboarded_user)
    sign_in @user
    @team = @user.current_team
  end

  test "creating an install shows its token once and stores only the digest" do
    post account_team_installs_url(@team), params: {install: {name: "lab cluster"}}

    assert_response :created
    install = @team.installs.sole
    token = response.body[/ncb_[1-9A-HJ-NP-Za-km-z]{32}/]
    assert token, "token shown on the create response"
    assert_equal install, Install.authenticate(token)
    refute_includes install.attributes.values.map(&:to_s), token
    assert_equal "pending", install.status

    get account_install_url(install)
    refute_includes response.body, token
  end

  test "contributors cannot set review fields" do
    post account_team_installs_url(@team), params: {install: {name: "lab", status: "approved", trusted: true}}
    install = @team.installs.sole
    assert_equal ["pending", false], [install.status, install.trusted]
  end

  test "resetting the token invalidates the old one" do
    install = create(:install, team: @team)
    old = install.token

    post reset_token_account_install_url(install)

    assert_response :success
    assert_nil Install.authenticate(old)
    assert_equal install, Install.authenticate(response.body[/ncb_[1-9A-HJ-NP-Za-km-z]{32}/])
  end
end
