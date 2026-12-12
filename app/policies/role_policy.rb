class RolePolicy < ApplicationPolicy
  def manage? = user.has_permission?("roles.manage")
end
