class AuditEventPolicy < ApplicationPolicy
  def index? = user.admin?
end
