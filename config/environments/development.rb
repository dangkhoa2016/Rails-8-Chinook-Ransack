require "active_support/core_ext/integer/time"

# Codespaces may replace the browser Origin with its local upstream origin.
# Recover the origin only when independent browser metadata confirms same-origin.
class CodespacesDevelopmentOrigin
  def initialize(app, external_origin, upstream_origin)
    @app = app
    @external_origin = external_origin
    @upstream_origin = upstream_origin
  end

  def call(env)
    request = ActionDispatch::Request.new(env)
    if request.base_url == @external_origin &&
        env["HTTP_ORIGIN"] == @upstream_origin &&
        env["HTTP_SEC_FETCH_SITE"] == "same-origin" &&
        env["HTTP_REFERER"].to_s.start_with?("#{@external_origin}/")
      env["HTTP_ORIGIN"] = @external_origin
    end

    @app.call(env)
  end
end

Rails.application.configure do
  if ENV["CODESPACES"] == "true"
    name = ENV["CODESPACE_NAME"].to_s
    domain = ENV["GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN"].to_s
    port = Integer(ENV.fetch("PORT", "3000"), 10, exception: false)
    if name.match?(/\A[a-z0-9-]+\z/) && domain.match?(/\A[a-z0-9-]+(?:\.[a-z0-9-]+)+\z/) && port && (1..65535).cover?(port)
      host = "#{name}-#{port}.#{domain}"
      config.hosts << host
      config.middleware.insert_before ActionDispatch::RequestId, CodespacesDevelopmentOrigin,
        "https://#{host}", "http://localhost:#{port}"
    end
  end

  # Settings specified here will take precedence over those in config/application.rb.

  # In the development environment your application's code is reloaded any time
  # it changes. This slows down response time but is perfect for development
  # since you don't have to restart the web server when you make code changes.
  config.enable_reloading = true

  # Do not eager load code on boot.
  config.eager_load = false

  # Show full error reports.
  config.consider_all_requests_local = true

  # Enable server timing
  config.server_timing = true

  # Enable/disable caching. By default caching is disabled.
  # Run rails dev:cache to toggle caching.
  if Rails.root.join("tmp/caching-dev.txt").exist?
    config.action_controller.perform_caching = true
    config.action_controller.enable_fragment_cache_logging = true

    config.cache_store = :memory_store
    config.public_file_server.headers = {
      "Cache-Control" => "public, max-age=#{2.days.to_i}"
    }
  else
    config.action_controller.perform_caching = false

    config.cache_store = :null_store
  end

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :local

  # Don't care if the mailer can't send.
  config.action_mailer.raise_delivery_errors = false
  config.action_mailer.perform_caching = false
  config.action_mailer.default_url_options = { host: 'localhost', port: 3000 }

  # Print deprecation notices to the Rails logger.
  config.active_support.deprecation = :log

  # Raise exceptions for disallowed deprecations.
  config.active_support.disallowed_deprecation = :raise

  # Tell Active Support which deprecation messages to disallow.
  config.active_support.disallowed_deprecation_warnings = []

  # Raise an error on page load if there are pending migrations.
  config.active_record.migration_error = :page_load

  # Highlight code that triggered database queries in logs.
  config.active_record.verbose_query_logs = true

  # Highlight code that enqueued background job in logs.
  config.active_job.verbose_enqueue_logs = true

  # Suppress logger output for asset requests.
  config.assets.quiet = true

  # Raises error for missing translations.
  # config.i18n.raise_on_missing_translations = true

  # Annotate rendered view with file names.
  # config.action_view.annotate_rendered_view_with_filenames = true

  # Uncomment if you wish to allow Action Cable access from any origin.
  # config.action_cable.disable_request_forgery_protection = true

  # Raise error when a before_action's only/except options reference missing actions
  config.action_controller.raise_on_missing_callback_actions = true
end
