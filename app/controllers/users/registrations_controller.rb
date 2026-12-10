# frozen_string_literal: true

class Users::RegistrationsController < Devise::RegistrationsController
  before_action :configure_sign_up_params, only: [:create]
  before_action :configure_account_update_params, only: [:update]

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

  private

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
