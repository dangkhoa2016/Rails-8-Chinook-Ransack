# Rails 8.1's policy DSL emits the legacy Feature-Policy header.
Rails.application.config.action_dispatch.default_headers["Permissions-Policy"] =
  "camera=(), microphone=(), geolocation=(), usb=(), payment=(), fullscreen=(self)"
