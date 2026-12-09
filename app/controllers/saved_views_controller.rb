class SavedViewsController < ApplicationController
  before_action :skip_authorization_check

  def create
    view = current_user.saved_views.build(params.require(:saved_view).permit(:name, :resource, :query_string))
    return head :bad_request unless WorkspaceCatalog::RESOURCES.include?(view.resource)
    return head :bad_request if view.query_string.to_s.length > 4000

    query = Rack::Utils.parse_nested_query(view.query_string.to_s)
      .except("partial_only", "export", "page", "return_query")
    view.query_string = query.to_query
    destination = polymorphic_path(WorkspaceCatalog.models.fetch(view.resource))
    destination += "?#{view.query_string}" if view.query_string.present?
    redirect_to destination,
      status: :see_other, **(view.save ? { notice: t("workspace.view_saved") } : { alert: view.errors.full_messages.to_sentence })
  rescue Rack::QueryParser::ParameterTypeError, Rack::QueryParser::InvalidParameterError
    head :bad_request
  end

  def destroy
    view = current_user.saved_views.find(params[:id])
    view.destroy!
    redirect_to polymorphic_path(WorkspaceCatalog.models.fetch(view.resource)), status: :see_other
  end
end
