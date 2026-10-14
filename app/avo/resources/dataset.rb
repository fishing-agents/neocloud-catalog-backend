# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Avo::Resources::Dataset < Avo::BaseResource
  self.default_sort_column = :version
  self.default_sort_direction = :desc

  def fields
    field :id, as: :id
    field :version, as: :text, readonly: true
    field :sha256, as: :text, readonly: true
    field :buckets_count, as: :number, readonly: true
    field :installs_count, as: :number, readonly: true
    field :payload, as: :code, language: "javascript", readonly: true, format_using: -> { JSON.pretty_generate(value) }, hide_on: :index
  end

  def actions
    action Avo::Actions::PublishDataset
  end
end
