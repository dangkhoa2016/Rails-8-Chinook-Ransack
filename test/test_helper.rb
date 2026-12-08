ENV["RAILS_ENV"] ||= "test"

if ENV["COVERAGE"] == "1"
  require "simplecov"

  SimpleCov.start do
    enable_coverage :branch
    track_files "app/**/*.rb"
    add_filter { |source| !source.filename.start_with?("#{SimpleCov.root}/app/") }
    use_merging false
    minimum_coverage line: 100 if ENV["CI"].present?
  end
end

require_relative "../config/environment"
Rails.application.eager_load! if ENV["COVERAGE"] == "1"
require "rails/test_help"

module ActiveSupport
  class TestCase
    parallelize(workers: ENV["COVERAGE"] == "1" ? 1 : :number_of_processors)
    fixtures :all
  end
end

# Helper để sign in trong controller tests
module AuthHelper
  def sign_in_as(user)
    delete destroy_user_session_path  # sign out trước
    post user_session_path, params: {
      user: { email: user.email, password: 'password123' }
    }
  end

  def sign_in_admin
    sign_in_as(users(:admin_user))
  end

  def sign_in_regular_user
    sign_in_as(users(:regular_user))
  end
end

module ActionDispatch
  class IntegrationTest
    include AuthHelper
  end
end
