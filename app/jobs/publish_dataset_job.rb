class PublishDatasetJob < ApplicationJob
  queue_as :default

  def perform
    Dataset.publish!
  end
end
