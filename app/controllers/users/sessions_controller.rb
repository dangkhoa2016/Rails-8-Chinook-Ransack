# frozen_string_literal: true

class Users::SessionsController < Devise::SessionsController
  def create
    super do |account|
      AuditEvent.create!(user: account, action: "login", resource_type: "User", resource_id: account.id)
    end
  end

  def destroy
    account = current_user
    super do
      AuditEvent.create!(user: account, action: "logout", resource_type: "User", resource_id: account.id) if account
    end
  end

  # Redirect to the previous page after a successful sign in
  def after_sign_in_path_for(resource)
    stored_location_for(resource) || root_path
  end

  def after_sign_out_path_for(_resource_or_scope)
    new_user_session_path
  end
end
