# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Avo::Resources::RunRecord < Avo::BaseResource
  def fields
    field :id, as: :id
    field :record_id, as: :text, readonly: true
    field :install, as: :belongs_to, readonly: true
    field :submission, as: :belongs_to, readonly: true
    field :status, as: :text, readonly: true
    field :failure, as: :text, readonly: true
    field :output_tokens_per_sec, as: :number, readonly: true
    field :ttft_p50_ms, as: :number, readonly: true
    field :observed_to, as: :date_time, readonly: true
    field :payload, as: :code, language: "javascript", readonly: true, format_using: -> { JSON.pretty_generate(value) }, hide_on: :index
  end
end
