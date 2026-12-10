class BulkActions::BaseController < ApplicationController
  include Sortable

  SELECTION_LIMIT = 50

  helper_method :bulk_action_create_path, :model

  before_action :authorize_bulk_action
  before_action :load_records, only: [:new, :create]
  before_action :check_limit, only: [:new, :create]
  before_action :require_selection, only: [:new, :create]

  def load_records
    relation = model.where(id: picked_ids).limit(SELECTION_LIMIT + 1)
    relation = relation.preload(:playlist, :track) if action_name == "new" && model == PlaylistTrack
    @records = relation.to_a
  end

  def create
    raise NotImplementedError, 'You must implement this method in your controller'
  end

  def model
    @model ||= begin
      model_name = params[:controller].to_s.split('/').second.to_s.singularize.classify
      model_name.safe_constantize || raise(NameError, "Unable to resolve model: #{model_name}")
    end
  end

  private

  def authorize_bulk_action
    authorize model, controller_name == "bulk_destroy" ? :bulk_destroy? : :bulk_update?
  end

  def bulk_action_create_path
    url_for(controller: params[:controller], action: :create, only_path: true)
  end

  def check_limit
    return if @records.size <= SELECTION_LIMIT

    @limit = SELECTION_LIMIT
    render partial: "bulk_actions/base/limit_exceeded", status: :unprocessable_entity
  end

  def require_selection
    return if @records.any?

    @error_message = t("workspace.no_selection")
    render :create, status: :unprocessable_entity
  end

  def picked_ids
    return @picked_ids if defined?(@picked_ids)

    @picked_ids = params[:picked_ids].to_s.split(',').map(&:strip).select { |id| id.match?(/\A[0-9]+\z/) }.uniq
  end
end
