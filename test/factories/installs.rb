# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
FactoryBot.define do
  factory :install do
    association :team
    name { "lab cluster" }

    factory :install_example do
      id { 42 }
      team_id { 42 }
      name { "Example" }
      status { "approved" }
      trusted { true }
      last_submission_at { DateTime.new(2023, 1, 3) }
      created_at { DateTime.new(2023, 1, 1) }
      updated_at { DateTime.new(2023, 1, 2) }
    end
  end
end
