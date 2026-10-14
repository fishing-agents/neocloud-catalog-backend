# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class DatasetsController < ActionController::API
  include ActionController::ConditionalGet

  def index
    expires_in 1.hour, public: true
    render json: {
      datasets: Dataset.ordered.limit(100).map { |d|
        {version: d.version, sha256: d.sha256, buckets: d.buckets_count, url: dataset_url(d, format: :json)}
      }
    }
  end

  def latest
    show_dataset(Dataset.latest)
  end

  def show
    show_dataset(Dataset.find_by(version: params[:version]))
  end

  private

  def show_dataset(dataset)
    return render(status: :not_found, json: {error: "no dataset"}) unless dataset
    expires_in 1.hour, public: true
    render json: dataset.payload if stale?(etag: dataset.sha256, public: true)
  end
end
