module AuditEventsHelper
  def audit_event_badge_class(action)
    case action
    when "create" then "workspace-badge-success"
    when "destroy", "reset" then "workspace-badge-danger"
    else "workspace-permission-badge"
    end
  end
end
