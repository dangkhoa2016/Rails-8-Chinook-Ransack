module Auditable
  extend ActiveSupport::Concern

  included do
    after_create { record_audit_event("create") }
    after_update { record_audit_event("update") if saved_changes? }
    after_destroy { record_audit_event("destroy") }
  end

  private

  def record_audit_event(action)
    return unless Current.user

    AuditEvent.create!(
      user: Current.user,
      action: action,
      resource_type: self.class.name,
      resource_id: id,
      changed_fields: action == "update" ? saved_changes.keys - %w[updated_at] : []
    )
  end
end
