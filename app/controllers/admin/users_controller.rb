module Admin
  class UsersController < BaseController
    before_action -> { authorize User, :manage? }
    before_action :load_account, only: %i[show edit update destroy lock unlock]

    def index
      @search = User.ransack(params[:q])
      @search.sorts = "name asc" if @search.sorts.empty?
      @pagy, @accounts = pagy(:offset, @search.result.includes(:access_role))
    end

    def show
      authorize AuditEvent, :index?
      @pagy, @events = pagy(:offset, AuditEvent.for_account(@account).includes(:user).recent)
    end

    def new
      @account = User.new
    end

    def create
      @account = User.new(account_params)
      User.transaction do
        refresh_administrator!
        @account.save!
        audit!(@account, "create", %w[name email role])
      end
      redirect_to admin_users_path, notice: t("administration.saved"), status: :see_other
    rescue ActiveRecord::RecordInvalid
      render :new, status: :unprocessable_entity
    end

    def edit; end

    def update
      User.transaction do
        refresh_accounts!
        @account.update!(account_params)
        audit!(@account, "update", @account.saved_changes.keys & %w[name email role])
      end
      redirect_to admin_users_path, notice: t("administration.saved"), status: :see_other
    rescue ActiveRecord::RecordInvalid
      render :edit, status: :unprocessable_entity
    end

    def destroy
      User.transaction do
        refresh_accounts!
        return reject_change if @account == current_user || !@account.destroy

        audit!(@account, "destroy")
      end
      redirect_to admin_users_path, notice: t("administration.removed"), status: :see_other
    end

    def lock
      User.transaction do
        refresh_accounts!
        return reject_change if @account == current_user || @account.last_active_administrator?

        @account.lock_access!(send_instructions: false)
        audit!(@account, "update", ["locked_at"])
      end
      redirect_to admin_users_path, notice: t("administration.saved"), status: :see_other
    end

    def unlock
      User.transaction do
        refresh_accounts!
        @account.unlock_access!
        audit!(@account, "update", ["locked_at"])
      end
      redirect_to admin_users_path, notice: t("administration.saved"), status: :see_other
    end

    private

    # SQLite serializes writers; reload before checking authority and account state.
    def refresh_accounts!
      refresh_administrator!
      @account.reload
    end

    def refresh_administrator!
      salt = current_user.authenticatable_salt
      current_user.reload
      unless current_user.admin? && current_user.active_for_authentication? && current_user.authenticatable_salt == salt
        raise Pundit::NotAuthorizedError
      end
    end

    def load_account
      @account = User.find(params[:id])
    end

    def account_params
      keys = %i[name email role]
      keys += %i[password password_confirmation] if action_name == "create"
      params.require(:user).permit(*keys)
    end

    def reject_change
      redirect_to admin_users_path, alert: t("administration.last_admin"), status: :see_other
    end
  end
end
