class BulkActions::BulkEditController < BulkActions::BaseController
  def create
    attributes = bulk_edit_params.transform_values { |value| value == "" ? nil : value }
    if attributes.blank?
      @error_message = I18n.t('base.bulk_action_no_fields')
      return render :create, status: :unprocessable_entity
    end

    records = @records.to_a
    model.transaction { persist_bulk_edits(records, attributes) }
    @updated_count = records.size
  rescue ActionController::ParameterMissing => e
    @error_message = e.message
    render :create, status: :unprocessable_entity
  rescue StandardError => e
    @error_message = e.message
    render :create, status: :unprocessable_entity
  end

  def new
    associations = model.reflect_on_all_associations(:belongs_to).index_by(&:foreign_key)
    @fields = (editable_fields.presence || default_fields).map do |field|
      name = associations[field]&.name&.to_s || field
      [model.human_attribute_name(name), name]
    end
  end

  private

  def persist_bulk_edits(records, attributes)
    records.each { |record| record.update!(attributes) }
  end

  def default_fields
    model.column_names - %w[id created_at updated_at]
  end

  def editable_fields
    []
  end

  def permitted_bulk_attributes
    association_foreign_keys = model.reflect_on_all_associations(:belongs_to).map(&:foreign_key)
    (default_fields + association_foreign_keys).uniq.map(&:to_sym)
  end

  def bulk_edit_params
    param_key = model.model_name.param_key
    source_params = params[param_key]
    return {} if source_params.blank?

    source_params.permit(*permitted_bulk_attributes).to_h
  end
end
