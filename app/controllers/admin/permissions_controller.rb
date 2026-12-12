module Admin
  class PermissionsController < BaseController
    def index
      authorize Permission, :manage?
      @permissions = Permission.order(:key)
      @roles = Role.order(:name).includes(:permissions)
    end
  end
end
