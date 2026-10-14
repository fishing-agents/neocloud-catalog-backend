# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
json.extract! install,
  :id,
  :team_id,
  :name,
  :status,
  :trusted,
  :last_submission_at,
  # 🚅 super scaffolding will insert new fields above this line.
  :created_at,
  :updated_at

# 🚅 super scaffolding will insert file-related logic above this line.

# Only present in the response that created the install.
json.token install.token if install.token
