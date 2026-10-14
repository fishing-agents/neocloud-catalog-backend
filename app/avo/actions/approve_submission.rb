# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Avo::Actions::ApproveSubmission < Avo::BaseAction
  self.name = "Approve batch"

  def fields
    field :note, as: :textarea
  end

  def handle(query:, fields:, current_user:, **)
    query.each { |submission| submission.approve!(current_user, note: fields[:note]) }
    succeed "Approved #{query.count} batch(es)."
  end
end
