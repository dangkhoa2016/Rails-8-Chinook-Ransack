module Admin
  class BaseController < ApplicationController
    private

    def audit!(record, action, fields = [])
      AuditEvent.create!(user: current_user, action: action, resource_type: record.class.name,
        resource_id: record.id, changed_fields: fields)
    end

  end
end
