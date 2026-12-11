class BulkActions::BulkDestroyController < BulkActions::BaseController
  def new
    prepare_plan
  end

  def create
    model.transaction do
      @records = model.where(id: picked_ids).order(:id).to_a
      prepare_plan
      actor = User.find_by(id: current_user.id)
      if @records.size != picked_ids.size || @records.size > SELECTION_LIMIT
        @error_message = t("workspace.deletion.changed")
      elsif @plan.blockers.any?
        @error_message = t("workspace.deletion.employee_blocked")
      elsif !actor || actor.authenticatable_salt != current_user.authenticatable_salt ||
          !actor.active_for_authentication? || !@plan.allowed?(actor)
        @error_message = t("workspace.deletion.forbidden")
      elsif confirmation_required? && !confirmed_plan?(actor)
        @error_message = t("workspace.deletion.changed")
      else
        @plan.destroy!
        @deleted_count = @plan.total
      end
    end

    render :new, status: :unprocessable_entity if @error_message
  rescue ActiveRecord::InvalidForeignKey, ActiveRecord::RecordNotDestroyed, ActiveRecord::RecordInvalid
    @error_message = t("workspace.deletion.failed")
    render :create, status: :unprocessable_entity
  end

  private

  def prepare_plan
    @plan = BulkActions::DeletionPlan.new(model, @records)
  end

  def confirmation_required?
    @plan.dependent? || params[:deletion_token].present?
  end

  def confirmed_plan?(actor)
    @plan.confirmed?(actor, params[:deletion_token]) &&
      (!@plan.dependent? || params[:confirm_dependencies] == "1")
  end
end
