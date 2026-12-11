require "test_helper"

class UserConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  test "simultaneous demotions cannot remove the last available administrator" do
    first = users(:admin_user)
    second = users(:regular_user)
    second.update!(role: "admin")
    ready = Queue.new
    start = Queue.new
    outcomes = [first.id, second.id].map do |id|
      Thread.new do
        User.connection_pool.with_connection do
          account = User.find(id)
          ready << true
          start.pop
          account.update(role: "user")
        end
      end
    end
    2.times { ready.pop }
    2.times { start << true }
    assert_equal [false, true], (outcomes.map(&:value).sort_by { |value| value ? 1 : 0 })
    assert_equal 1, User.where(role: "admin").count
  ensure
    first&.reload&.update!(role: "admin")
    second&.reload&.update!(role: "user")
  end
end
