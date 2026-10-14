# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Install < ApplicationRecord
  # 🚅 add concerns above.

  STATUSES = %w[pending approved suspended].freeze
  # Approved submissions after which an install's batches skip manual review (none rejected).
  TRUST_AFTER = 3

  # The raw ingest token; only set right after create or reset_token!, never stored.
  attr_reader :token
  # 🚅 add attribute accessors above.

  belongs_to :team
  # 🚅 add belongs_to associations above.

  has_many :submissions, dependent: :destroy
  has_many :run_records, dependent: :delete_all
  # 🚅 add has_many associations above.

  # 🚅 add has_one associations above.

  # 🚅 add scopes above.

  validates :name, presence: true
  validates :status, inclusion: {in: STATUSES}
  # 🚅 add validations above.

  before_validation :generate_token, on: :create
  # 🚅 add callbacks above.

  # 🚅 add delegations above.

  def self.authenticate(token)
    return if token.blank?
    find_by(token_digest: digest(token))
  end

  def self.digest(token)
    OpenSSL::Digest::SHA256.hexdigest(token)
  end

  def reset_token!
    generate_token
    save!
  end

  def approve!
    update!(status: "approved")
  end

  def suspend!
    update!(status: "suspended", trusted: false)
  end

  def suspended?
    status == "suspended"
  end

  def refresh_trust!
    return if trusted? || suspended?
    return if submissions.where(status: "rejected").exists?
    update!(trusted: true) if submissions.where(status: "approved").count >= TRUST_AFTER
  end

  # 🚅 add methods above.

  private

  def generate_token
    @token = "ncb_#{SecureRandom.base58(32)}"
    self.token_digest = self.class.digest(@token)
  end
end
