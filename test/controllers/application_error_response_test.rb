require "test_helper"

class ApplicationErrorResponseTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers

  class ErrorController < ApplicationController
    skip_before_action :authenticate_user!
    before_action :skip_authorization_check
    rescue_from ArgumentError, with: :render_500

    def index
      raise ArgumentError, "private diagnostic message"
    end
  end

  tests ErrorController

  test "the internal error response renders the public error page without diagnostic details" do
    with_routing do |routes|
      routes.draw { get "error" => "application_error_response_test/error#index" }
      get :index

      assert_response :internal_server_error
      assert_includes response.body, "We're sorry"
      assert_not_includes response.body, "private diagnostic message"
    end
  end
end
