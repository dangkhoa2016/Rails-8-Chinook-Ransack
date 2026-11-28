require "test_helper"

module ApplicationCable
  class ConnectionTest < ActionCable::Connection::TestCase
    test "the mounted Cable server uses the application connection class" do
      configuration = ActionCable.server.config

      assert_equal "/cable", configuration.mount_path
      assert_equal ApplicationCable::Connection, configuration.connection_class.call

      connect configuration.mount_path
      assert_instance_of ApplicationCable::Connection, connection
    end
  end
end
