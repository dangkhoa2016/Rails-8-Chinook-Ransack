class BulkActions::Albums::BulkDestroyController < BulkActions::BulkDestroyController
  def model
    Album
  end

end
