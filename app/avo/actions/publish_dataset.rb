# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Avo::Actions::PublishDataset < Avo::BaseAction
  self.name = "Publish dataset now"
  self.standalone = true

  def handle(**)
    dataset = Dataset.publish!
    succeed(dataset ? "Dataset #{dataset.version}: #{dataset.buckets_count} configuration(s)." : "Nothing to publish.")
  end
end
