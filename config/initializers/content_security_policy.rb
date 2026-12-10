Rails.application.configure do
  iframe_enabled = ENV.fetch("CHINOOK_IFRAME_ENABLED", "0")
  raise ArgumentError, "Invalid CHINOOK_IFRAME_ENABLED" unless %w[0 1].include?(iframe_enabled)

  frame_ancestors = [:none]
  if iframe_enabled == "1"
    frame_ancestors = ENV.fetch("CHINOOK_FRAME_ANCESTORS", "").split(",", -1).map(&:strip).uniq
    origin_pattern = %r{\Ahttps://[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)*(?::([0-9]{1,5}))?\z}i
    invalid_origins = frame_ancestors.any? do |origin|
      match = origin_pattern.match(origin)
      !match || (match[1] && !match[1].to_i.between?(1, 65_535))
    end
    if frame_ancestors.empty? || invalid_origins
      raise ArgumentError, "CHINOOK_FRAME_ANCESTORS must contain exact HTTPS origins"
    end

    config.action_dispatch.default_headers.delete("X-Frame-Options")
    session_key = "_#{Rails.application.railtie_name.chomp("_application")}_session"
    config.session_store :cookie_store, key: session_key, secure: true, httponly: true, same_site: :none, partitioned: true
  end

  config.content_security_policy do |policy|
    policy.default_src :self
    policy.font_src :self, :data
    policy.img_src :self, :data, :blob
    policy.object_src :none
    policy.script_src :self
    policy.style_src :self, :unsafe_inline
    policy.connect_src :self
    policy.base_uri :self
    policy.form_action :self
    policy.frame_ancestors(*frame_ancestors)
  end

  config.content_security_policy_nonce_generator = ->(request) { request.session[:csp_nonce] ||= SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src]
end
