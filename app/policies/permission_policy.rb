class PermissionPolicy < ApplicationPolicy
  def manage? = user.has_permission?("permissions.manage")
end
