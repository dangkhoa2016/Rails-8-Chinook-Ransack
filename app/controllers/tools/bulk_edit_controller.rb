module Tools
	class BulkEditController < ApplicationController
    def index
      fields = params[:fields].to_s.split(',').map(&:strip).reject(&:blank?)
      return invalid_request("Fields are required") if fields.blank?

      model_name = params[:model].to_s.singularize.classify
      return invalid_request("Model is required") if model_name.blank?

      model_class = model_name.safe_constantize
      return invalid_request("Invalid model") unless WorkspaceCatalog.models.value?(model_class)
      authorize model_class, :bulk_update?
      fields &= model_class.column_names + model_class.reflect_on_all_associations(:belongs_to).map { |association| association.name.to_s }
      fields -= %w[id]

      render partial: 'tools/bulk_actions/bulk_edit_form', locals: { record: model_class.new, fields: fields }
    end

    private

    def invalid_request(message)
      skip_authorization
      render json: { error: message }, status: :bad_request
    end
  end
end
