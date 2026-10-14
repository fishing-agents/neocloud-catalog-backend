# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class PublishDatasetJob < ApplicationJob
  queue_as :default

  def perform
    Dataset.publish!
  end
end
