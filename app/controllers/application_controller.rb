class ApplicationController < ActionController::Base
  include Pagy::Backend
  include Pundit::Authorization

  around_action :use_locale
  before_action :set_page_size
  before_action :authenticate_user!
  around_action :set_current_user
  after_action  :verify_authorized, unless: :devise_controller?

  rescue_from Pagy::OverflowError,        with: :handle_pagy_overflow
  rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found
  rescue_from Pundit::NotAuthorizedError,  with: :handle_not_authorized
  rescue_from Exception,                   with: :render_500 if Rails.env.production?

  # Use in controllers to skip verify_authorized (e.g. home)
  def skip_authorization_check
    skip_authorization
  end

  private

  # Single-record deletes never cascade without an explicit bulk deletion preview.
  def destroy_catalog_record(record)
    error = nil
    record.class.transaction do
      plan = BulkActions::DeletionPlan.new(record.class, [record])
      if plan.blockers.any?
        error = t("workspace.deletion.employee_blocked")
      elsif plan.dependent?
        error = t("workspace.deletion.single_blocked")
      else
        record.destroy!
      end
    end
    return true unless error

    respond_to do |format|
      format.html { redirect_to record, status: :see_other, alert: error }
      format.json { render json: { error: error }, status: :unprocessable_entity }
    end
    false
  rescue ActiveRecord::InvalidForeignKey, ActiveRecord::RecordNotDestroyed, ActiveRecord::RecordInvalid
    error = t("workspace.deletion.failed")
    respond_to do |format|
      format.html { redirect_to record, status: :see_other, alert: error }
      format.json { render json: { error: error }, status: :unprocessable_entity }
    end
    false
  end

  def set_current_user(&action)
    Current.set(user: current_user, &action)
  end

  def handle_pagy_overflow(exception)
    redirect_to url_for(page: exception.pagy.last), alert: 'Page not found, redirected to last page.'
  end

  def handle_not_found(exception)
    respond_to do |format|
      format.html { redirect_to root_path, alert: 'Record not found.' }
      format.json { render json: { error: exception.message }, status: :not_found }
    end
  end

  def handle_not_authorized(_exception)
    respond_to do |format|
      format.html { redirect_to root_path, alert: 'You are not authorized to perform this action.' }
      format.json { render json: { error: 'Forbidden' }, status: :forbidden }
    end
  end

  def use_locale(&action)
    requested = params[:locale].to_s.presence || cookies[:locale]
    locale = I18n.available_locales.find { |available| available.to_s == requested }
    cookies[:locale] = { value: locale, expires: 1.year.from_now } if locale && params[:locale].present?
    I18n.with_locale(locale || I18n.default_locale, &action)
  end

  def set_page_size
    return unless params[:per_page].present?

    setting = params[:per_page].to_i

    # Hard limit: reject anything outside allowed list or above max
    if setting <= 0 || setting > ApplicationHelper::MAX_PER_PAGE || ApplicationHelper::PAGE_SIZES.exclude?(setting)
      setting = Pagy::DEFAULT[:limit]
    end

    cookies[:per_page] = { value: setting, expires: 1.year.from_now }
  end

  def render_500(exception)
    Rails.logger.error(exception.message)
    render file: Rails.root.join('public', '500.html'), status: 500, layout: false
  end
end
