# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Submission < ApplicationRecord
  STATUSES = %w[pending approved rejected].freeze

  belongs_to :team
  belongs_to :install
  belongs_to :reviewed_by, class_name: "User", optional: true
  has_many :run_records, dependent: :delete_all

  validates :status, inclusion: {in: STATUSES}

  scope :awaiting_review, -> { where(status: "pending").order(:created_at) }

  # Approves without a reviewer when the install has earned trust and no check flagged
  # the batch; anything else waits for a moderator.
  def auto_review!
    return unless install.status == "approved" && install.trusted? && flags.empty?
    update!(status: "approved", reviewed_at: Time.current, review_note: "auto")
  end

  def approve!(user, note: nil)
    transaction do
      update!(status: "approved", reviewed_by: user, reviewed_at: Time.current, review_note: note)
      install.refresh_trust!
    end
  end

  def reject!(user, note: nil)
    transaction do
      update!(status: "rejected", reviewed_by: user, reviewed_at: Time.current, review_note: note)
      install.update!(trusted: false)
    end
  end
end
