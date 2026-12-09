class BulkActions::Artists::BulkEditController < BulkActions::BulkEditController
  def model
    Artist
  end

  private

  def editable_fields
    %w[name created_at updated_at]
  end
end
