class AuditEventsController < ApplicationController
  def index
    authorize AuditEvent
    @pagy, @events = pagy(AuditEvent.includes(:user).order(created_at: :desc, id: :desc))
  end
end
