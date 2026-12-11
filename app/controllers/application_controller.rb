class ApplicationController < ActionController::Base
  include Pagy::Method
  include Pundit::Authorization

  around_action :use_locale
  before_action :set_page_size
  before_action :authenticate_user!

  RATE_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new(size: 4.megabytes)
  rate_limit to: 20, within: 5.minutes, store: RATE_LIMIT_STORE, scope: "authentication", name: "writes",
    if: -> { rate_limits_enabled? && devise_controller? && request.post? && action_name == "create" }, with: -> { head :too_many_requests }
  rate_limit to: 300, within: 1.minute, store: RATE_LIMIT_STORE, scope: "workspace", name: "requests",
    by: -> { current_user.id }, if: -> { rate_limits_enabled? && !devise_controller? && current_user.present? },
    with: -> { head :too_many_requests }
  rate_limit to: 10, within: 1.minute, store: RATE_LIMIT_STORE, scope: "workspace", name: "exports",
    by: -> { current_user.id },
    if: -> { rate_limits_enabled? && !devise_controller? && current_user.present? && (params[:export].present? || request.format.csv?) },
    with: -> { head :too_many_requests }
  around_action :set_current_user
  after_action  :verify_authorized, unless: :devise_controller?

  rescue_from Pagy::RangeError,        with: :handle_pagy_overflow
  rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found
  rescue_from Pundit::NotAuthorizedError,  with: :handle_not_authorized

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
    redirect_to url_for(only_path: true, params: request.query_parameters.merge("page" => exception.pagy.last)), alert: 'Page not found, redirected to last page.'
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
    iframe_enabled = ENV["CHINOOK_IFRAME_ENABLED"] == "1"
    stored = iframe_enabled ? session[:locale] : cookies[:locale]
    requested = params[:locale].to_s.presence
    locale = I18n.available_locales.find { |available| available.to_s == (requested || stored) }
    if iframe_enabled
      locale ||= I18n.available_locales.find { |available| available.to_s == stored }
    elsif locale && requested
      cookies[:locale] = { value: locale, expires: 1.year.from_now }
    end
    I18n.with_locale(locale || I18n.default_locale, &action)
  ensure
    # Preserve the preference even when authentication rotates or clears the session.
    session[:locale] = locale.to_s if iframe_enabled && locale && session[:locale] != locale.to_s
  end

  def set_page_size
    return if action_name == "json_list_for_select_element" || params[:export].present?
    return unless params[:per_page].present? && (request.format.html? || request.format.turbo_stream?)

    cookies[:per_page] = { value: lookup_page_size, expires: 1.year.from_now }
  end

  def lookup_page_size
    setting = Integer(params[:per_page].to_s, 10, exception: false)
    ApplicationHelper::PAGE_SIZES.include?(setting) ? setting : Pagy::OPTIONS[:limit]
  end

  # Explicit internal-error handlers may use this response; other errors use Rails middleware.
  def render_500(exception)
    Rails.logger.error(exception.message)
    render file: Rails.root.join('public', '500.html'), status: 500, layout: false
  end

  def rate_limits_enabled?
    Rails.env.production? || ENV["CHINOOK_RATE_LIMIT_TEST"] == "1"
  end
end
