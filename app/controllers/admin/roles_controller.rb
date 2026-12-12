module Admin
  class RolesController < BaseController
    before_action -> { authorize Role, :manage? }
    before_action :load_role, only: %i[edit update destroy]

    def index
      @roles = Role.order(:name).includes(:permissions)
    end

    def new
      @role = Role.new
    end

    def create
      @role = Role.new(role_params)
      save_role(:new, "create")
    end

    def edit; end

    def update
      @role.assign_attributes(role_params)
      save_role(:edit, "update")
    end

    def destroy
      Role.transaction do
        @role.destroy!
        audit!(@role, "destroy")
      end
      redirect_to admin_roles_path, notice: t("administration.removed"), status: :see_other
    rescue ActiveRecord::RecordNotDestroyed
      redirect_to admin_roles_path, alert: t("administration.protected_role"), status: :see_other
    end

    private

    def load_role
      @role = Role.find(params[:id])
    end

    def role_params
      keys = %i[name description]
      keys << :key if action_name == "create"
      params.require(:role).permit(*keys)
    end

    def save_role(template, action)
      Role.transaction do
        @role.save!
        unless @role.fixed_access?
          ids = Array(params.dig(:role, :permission_ids)).reject(&:blank?).map(&:to_s).uniq
          grants = Permission.where(key: Permission::WRITE_KEYS, id: ids)
          if grants.size != ids.size
            @role.errors.add(:permissions, :invalid)
            raise ActiveRecord::RecordInvalid, @role
          end
          @role.permissions = grants
        end
        audit!(@role, action, %w[name description permissions])
      end
      redirect_to admin_roles_path, notice: t("administration.saved"), status: :see_other
    rescue ActiveRecord::RecordInvalid
      render template, status: :unprocessable_entity
    end
  end
end
