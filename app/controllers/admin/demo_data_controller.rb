module Admin
  class DemoDataController < BaseController
    before_action -> { authorize DemoDataReset, :reset? }

    def show
      @counts = WorkspaceCatalog.models.transform_values(&:count)
    end

    def create
      DemoDataReset.call(actor: current_user)
      redirect_to admin_demo_data_path, notice: t("administration.reset_done"), status: :see_other
    rescue ActiveRecord::ActiveRecordError
      redirect_to admin_demo_data_path, alert: t("administration.reset_failed"), status: :see_other
    end
  end
end
