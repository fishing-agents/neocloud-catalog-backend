# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
require "test_helper"

class DatasetsControllerTest < ActionDispatch::IntegrationTest
  test "latest is 404 before anything is published" do
    get latest_dataset_url
    assert_response :not_found
  end

  test "latest is public, cacheable and versioned" do
    dataset = Dataset.publish!

    get latest_dataset_url
    assert_response :success
    assert_equal "observed-performance/v1", response.parsed_body["schema"]
    assert_equal "CC-BY-4.0", response.parsed_body["licence"]
    assert_includes response.headers["Cache-Control"], "public"

    get latest_dataset_url, headers: {"If-None-Match" => response.headers["ETag"]}
    assert_response :not_modified

    get dataset_url(dataset)
    assert_equal dataset.version, response.parsed_body["version"]

    get datasets_url
    assert_equal [dataset.version], response.parsed_body["datasets"].map { |d| d["version"] }
  end

  test "the probe path answers" do
    get rails_health_check_url
    assert_response :success
  end
end
