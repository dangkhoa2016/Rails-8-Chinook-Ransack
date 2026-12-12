# frozen_string_literal: true

class Users::RegistrationsController < Devise::RegistrationsController
  before_action :require_self_registration, only: [:new, :create]
  before_action :configure_sign_up_params, only: [:create]
  before_action :configure_account_update_params, only: [:update]

  def create
    super do |account|
      if account.persisted?
        AuditEvent.create!(user: account, action: "register", resource_type: "User", resource_id: account.id)
      end
    end
  end

  def destroy
    User.transaction do
      resource.reload
      if resource.last_active_administrator?
        redirect_to edit_user_registration_path, alert: t("administration.last_admin"), status: :see_other
      else
        super
      end
    end
  end

  protected

  def update_resource(account, attributes)
    super.tap do |updated|
      if updated
        fields = account.saved_changes.keys & %w[name email encrypted_password]
        fields = fields.map { |field| field == "encrypted_password" ? "password" : field }
        if fields.any?
          AuditEvent.create!(user: account, action: "update_profile", resource_type: "User", resource_id: account.id, changed_fields: fields)
        end
      end
    end
  end

  private

  def require_self_registration
    head :forbidden unless User.self_registration_enabled?
  end

  def configure_sign_up_params
    devise_parameter_sanitizer.permit(:sign_up, keys: [:name])
  end

  def configure_account_update_params
    devise_parameter_sanitizer.permit(:account_update, keys: [:name])
  end

  # Self-registration accepts profile fields only; role is not user-controlled.
  def sign_up_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation)
  end
end
