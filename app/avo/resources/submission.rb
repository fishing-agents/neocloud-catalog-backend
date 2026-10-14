# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Avo::Resources::Submission < Avo::BaseResource
  self.includes = [:install, :reviewed_by]
  self.default_sort_column = :created_at
  self.default_sort_direction = :asc

  def fields
    field :id, as: :id
    field :install, as: :belongs_to, readonly: true
    field :status, as: :badge, options: {info: "pending", success: "approved", danger: "rejected"}
    field :records_count, as: :number, readonly: true
    field :duplicates_count, as: :number, readonly: true
    field :flags, as: :code, language: "javascript", readonly: true, format_using: -> { value.join("\n") }
    field :reviewed_by, as: :belongs_to, readonly: true
    field :reviewed_at, as: :date_time, readonly: true
    field :review_note, as: :textarea, readonly: true
    field :created_at, as: :date_time, readonly: true
    field :run_records, as: :has_many
  end

  def filters
    filter Avo::Filters::StatusFilter, arguments: {statuses: ::Submission::STATUSES}
  end

  def actions
    action Avo::Actions::ApproveSubmission
    action Avo::Actions::RejectSubmission
  end
end
