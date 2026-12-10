class AuditEventPolicy < ApplicationPolicy
  def index? = user.has_permission?("audit_events.read")
end
