# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Avo::Actions::RejectSubmission < Avo::BaseAction
  self.name = "Reject batch"
  self.message = "The install loses trust and its next batches are reviewed again."

  def fields
    field :note, as: :textarea
  end

  def handle(query:, fields:, current_user:, **)
    query.each { |submission| submission.reject!(current_user, note: fields[:note]) }
    succeed "Rejected #{query.count} batch(es)."
  end
end
