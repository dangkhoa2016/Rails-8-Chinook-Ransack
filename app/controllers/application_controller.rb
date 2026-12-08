class ApplicationController < ActionController::Base
  include Pagy::Method
  include Pundit::Authorization

  before_action :set_locale, :set_page_size
  before_action :authenticate_user!
  after_action  :verify_authorized, unless: :devise_controller?

  rescue_from Pagy::RangeError,        with: :handle_pagy_overflow
  rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found
  rescue_from Pundit::NotAuthorizedError,  with: :handle_not_authorized
  rescue_from Exception,                   with: :render_500 if Rails.env.production?

  # Use in controllers to skip verify_authorized (e.g. home)
  def skip_authorization_check
    skip_authorization
  end

  private

  def handle_pagy_overflow(exception)
    redirect_to url_for(only_path: true, params: request.query_parameters.merge("page" => exception.pagy.last)), alert: 'Page not found, redirected to last page.'
  end

  def handle_not_found(exception)
    respond_to do |format|
      format.html { redirect_to root_path, alert: 'Record not found.' }
      format.json { render json: { error: exception.message }, status: :not_found }
    end
  end

  def handle_not_authorized(exception)
    respond_to do |format|
      format.html { redirect_to root_path, alert: 'You are not authorized to perform this action.' }
      format.json { render json: { error: 'Forbidden' }, status: :forbidden }
    end
  end

  # Cache helper — use in controllers to cache query results
  def cache_fetch(key, expires_in: 1.hour, &block)
    Rails.cache.fetch(key, expires_in: expires_in, &block)
  end

  def set_locale
    locale = params[:locale]&.strip
    return unless locale.present?

    locale = if locale && I18n.available_locales.include?(locale.to_sym)
      locale
    else
      cookies[:locale].presence || I18n.default_locale
    end

    I18n.locale = locale
    cookies[:locale] = { value: locale, expires: 1.year.from_now }
  end

  def set_page_size
    return unless params[:per_page].present?

    setting = params[:per_page].to_i

    # Hard limit: reject anything outside allowed list or above max
    if setting <= 0 || setting > ApplicationHelper::MAX_PER_PAGE || ApplicationHelper::PAGE_SIZES.exclude?(setting)
      setting = Pagy::OPTIONS[:limit]
    end

    cookies[:per_page] = { value: setting, expires: 1.year.from_now }
  end

  def render_500(exception)
    Rails.logger.error(exception.message)
    render file: Rails.root.join('public', '500.html'), status: 500, layout: false
  end
end
