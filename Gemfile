source "https://rubygems.org"

ruby "3.4.13"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.4", ">= 8.1.4.1"

# The original asset pipeline for Rails [https://github.com/rails/sprockets-rails]
gem "sprockets-rails"

# Use sqlite3 as the database for Active Record
gem "sqlite3", ">= 1.4"

# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"

# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"

# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"

# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"

# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem "jbuilder"

# Bundle and process CSS [https://github.com/rails/cssbundling-rails]
gem 'cssbundling-rails'

# The Best Pagination Ruby Gem [https://github.com/ddnexus/pagy]
gem 'pagy', '~> 43.8'

# Ransack will help you easily add searching to your Rails application, without any additional dependencies [https://github.com/activerecord-hackery/ransack]
gem "ransack", "~> 4.2"

# Authentication [https://github.com/heartcombo/devise]
gem "devise", "~> 5.0"

# Authorization [https://github.com/varvet/pundit]
gem "pundit", "~> 2.4"

# Use Redis adapter to run Action Cable in production
# gem "redis", ">= 4.0.1"

# Use Kredis to get higher-level data types in Redis [https://github.com/rails/kredis]
# gem "kredis"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
# gem "image_processing", "~> 1.2"

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ]
end

group :development do
  gem "rubocop", "~> 1.75", require: false
  gem "rubocop-rails", "~> 2.30", require: false

  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"

  # Add speed badges [https://github.com/MiniProfiler/rack-mini-profiler]
  # gem "rack-mini-profiler"

  # Speed up commands on slow machines / big apps [https://github.com/rails/spring]
  # gem "spring"

  # Shim to load environment variables from .env into ENV in development [https://github.com/bkeepers/dotenv]
  gem 'dotenv-rails'
end

group :test do
  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  # Upstream Chrome 158 session-reset fix (PR #2868); use the next fixed RubyGems release when available.
  gem "capybara", git: "https://github.com/teamcapybara/capybara.git", ref: "2171fc39b83c8711bd7d9db84785e729f4c5f466"
  gem "selenium-webdriver"
  gem "simplecov", "~> 0.22", require: false
end

# CSV exports
gem "csv", "~> 3.3"

# Keep the JSON runtime within the supported 2.x API.
gem "json", "~> 2.21", ">= 2.21.2"
