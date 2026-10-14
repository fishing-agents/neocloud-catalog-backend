# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Avo::Resources::Install < Avo::BaseResource
  self.includes = [:team]

  def fields
    field :id, as: :id
    field :team, as: :belongs_to
    field :name, as: :text
    field :status, as: :badge, options: {info: "pending", success: "approved", danger: "suspended"}
    field :trusted, as: :boolean, readonly: true
    field :reporter_uuid, as: :text, readonly: true
    field :last_submission_at, as: :date_time, readonly: true
    field :submissions, as: :has_many
  end

  def filters
    filter Avo::Filters::StatusFilter, arguments: {statuses: ::Install::STATUSES}
  end

  def actions
    action Avo::Actions::ApproveInstall
    action Avo::Actions::SuspendInstall
    action Avo::Actions::TrustInstall
  end
end
