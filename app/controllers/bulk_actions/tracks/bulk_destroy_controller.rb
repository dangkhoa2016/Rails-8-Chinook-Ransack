class BulkActions::Tracks::BulkDestroyController < BulkActions::BulkDestroyController
  def model
    Track
  end
end
