# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
# Raw run records are kept only as long as the publication window needs them.
class PurgeExpiredRecordsJob < ApplicationJob
  queue_as :default

  def perform(now: Time.current)
    cutoff = now - Dataset::WINDOW
    RunRecord.where(observed_to: ...cutoff).delete_all
    # Rejected batches stay: they keep withholding trust from their install.
    Submission.where(created_at: ...cutoff).where.not(status: "rejected").where.not(id: RunRecord.select(:submission_id)).delete_all
  end
end
