class UserPolicy < ApplicationPolicy
  def manage? = user.has_permission?("users.manage")
end
