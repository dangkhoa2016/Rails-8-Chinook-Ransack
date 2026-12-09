class BulkActions::Albums::BulkEditController < BulkActions::BulkEditController
  def model
    Album
  end

  private

  def editable_fields
    %w[title artist created_at updated_at]
  end
  
  def bulk_edit_params
    params.require(:album).permit(:title, :artist_id, :created_at, :updated_at).to_h
  end
end
