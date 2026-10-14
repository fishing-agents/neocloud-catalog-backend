# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
require "controllers/api/v1/test"

class Api::V1::InstallsControllerTest < Api::Test
  setup do
    # See `test/controllers/api/test.rb` for common set up for API tests.

    @install = build(:install, team: @team)
    @other_installs = create_list(:install, 3)

    @another_install = create(:install, team: @team)

    # 🚅 super scaffolding will insert file-related logic above this line.
    @install.save
    @another_install.save

    @original_hide_things = ENV["HIDE_THINGS"]
    ENV["HIDE_THINGS"] = "false"
    Rails.application.reload_routes!
  end

  teardown do
    ENV["HIDE_THINGS"] = @original_hide_things
    Rails.application.reload_routes!
  end

  # This assertion is written in such a way that new attributes won't cause the tests to start failing, but removing
  # data we were previously providing to users _will_ break the test suite.
  def assert_proper_object_serialization(install_data)
    # Fetch the install in question and prepare to compare it's attributes.
    install = Install.find(install_data["id"])

    assert_equal_or_nil install_data["name"], install.name
    # 🚅 super scaffolding will insert new fields above this line.

    assert_equal install_data["team_id"], install.team_id
  end

  test "index" do
    # Fetch and ensure nothing is seriously broken.
    get "/api/v1/teams/#{@team.id}/installs", params: {access_token: access_token}
    assert_response :success

    # Make sure it's returning our resources.
    install_ids_returned = response.parsed_body.map { |install| install["id"] }
    assert_includes(install_ids_returned, @install.id)

    # But not returning other people's resources.
    assert_not_includes(install_ids_returned, @other_installs[0].id)

    # And that the object structure is correct.
    assert_proper_object_serialization response.parsed_body.first
  end

  test "show" do
    # Fetch and ensure nothing is seriously broken.
    get "/api/v1/installs/#{@install.id}", params: {access_token: access_token}
    assert_response :success

    # Ensure all the required data is returned properly.
    assert_proper_object_serialization response.parsed_body

    # Also ensure we can't do that same action as another user.
    get "/api/v1/installs/#{@install.id}", params: {access_token: another_access_token}
    assert_response :not_found
  end

  test "create" do
    # Use the serializer to generate a payload, but strip some attributes out.
    params = {access_token: access_token}
    install_data = JSON.parse(build(:install, team: nil).api_attributes.to_json)
    install_data.except!("id", "team_id", "created_at", "updated_at")
    params[:install] = install_data

    post "/api/v1/teams/#{@team.id}/installs", params: params
    assert_response :success

    # # Ensure all the required data is returned properly.
    assert_proper_object_serialization response.parsed_body

    # Also ensure we can't do that same action as another user.
    post "/api/v1/teams/#{@team.id}/installs",
      params: params.merge({access_token: another_access_token})
    assert_response :not_found
  end

  test "update" do
    # Post an attribute update ensure nothing is seriously broken.
    put "/api/v1/installs/#{@install.id}", params: {
      access_token: access_token,
      install: {
        name: "Alternative String Value",
        # 🚅 super scaffolding will also insert new fields above this line.
      }
    }

    assert_response :success

    # Ensure all the required data is returned properly.
    assert_proper_object_serialization response.parsed_body

    # But we have to manually assert the value was properly updated.
    @install.reload
    assert_equal @install.name, "Alternative String Value"
    # 🚅 super scaffolding will additionally insert new fields above this line.

    # Also ensure we can't do that same action as another user.
    put "/api/v1/installs/#{@install.id}", params: {access_token: another_access_token}
    assert_response :not_found
  end

  test "destroy" do
    # Delete and ensure it actually went away.
    assert_difference("Install.count", -1) do
      delete "/api/v1/installs/#{@install.id}", params: {access_token: access_token}
      assert_response :success
    end

    # Also ensure we can't do that same action as another user.
    delete "/api/v1/installs/#{@another_install.id}", params: {access_token: another_access_token}
    assert_response :not_found
  end
end
