require "test_helper"
require "minitest/mock"
require_relative "../../db/chinook_data"

class SeedSecurityTest < ActiveSupport::TestCase
  SEED_KEYS = %w[CHINOOK_DEMO_SEED ADMIN_EMAIL ADMIN_PASSWORD USER_EMAIL USER_PASSWORD].freeze
  ADMIN = {
    "CHINOOK_DEMO_SEED" => "1",
    "ADMIN_EMAIL" => "private-admin@example.invalid",
    "ADMIN_PASSWORD" => "test-admin-password-123"
  }.freeze
  VIEWER = {
    "USER_EMAIL" => "private-viewer@example.invalid",
    "USER_PASSWORD" => "test-viewer-password-123"
  }.freeze

  test "production without opt-in does not seed even with credentials" do
    assert_no_difference("User.count") do
      without_import { seed(ADMIN.except("CHINOOK_DEMO_SEED")) }
    end
  end

  test "production requires both administrator variables before importing" do
    message = "ADMIN_EMAIL and ADMIN_PASSWORD must both be configured"
    assert_rejected({ "CHINOOK_DEMO_SEED" => "1" }, message)
    assert_rejected(ADMIN.except("ADMIN_EMAIL"), message)
    assert_rejected(ADMIN.except("ADMIN_PASSWORD"), message)
  end

  test "explicit empty and whitespace credentials never fall back" do
    [ "", "  " ].each do |blank|
      assert_rejected(ADMIN.merge("ADMIN_EMAIL" => blank), "ADMIN_EMAIL and ADMIN_PASSWORD must both be configured")
      assert_rejected(ADMIN.merge("ADMIN_PASSWORD" => blank), "ADMIN_EMAIL and ADMIN_PASSWORD must both be configured")
      assert_rejected(ADMIN.merge(VIEWER).merge("USER_PASSWORD" => blank), "USER_EMAIL and USER_PASSWORD must both be configured")
      assert_rejected({ "ADMIN_PASSWORD" => blank }, "ADMIN_EMAIL and ADMIN_PASSWORD must both be configured", environment: "development")
    end
  end

  test "production rejects weak and published demo passwords" do
    [ "short", "password123" ].each do |password|
      assert_rejected(ADMIN.merge("ADMIN_PASSWORD" => password),
        "ADMIN_PASSWORD must be at least 16 characters")
      assert_rejected(ADMIN.merge(VIEWER).merge("USER_PASSWORD" => password),
        "USER_PASSWORD must be at least 16 characters")
    end
  end

  test "viewer is optional but a supplied pair must be complete" do
    assert_rejected(ADMIN.merge(VIEWER.except("USER_EMAIL")), "USER_EMAIL and USER_PASSWORD must both be configured")
    assert_rejected(ADMIN.merge(VIEWER.except("USER_PASSWORD")), "USER_EMAIL and USER_PASSWORD must both be configured")
    ChinookData.stub(:load!, nil) do
      assert_difference("User.count", 1) { seed(ADMIN) }
      assert_nil User.find_by(email: VIEWER.fetch("USER_EMAIL"))
    end
  end

  test "seed account emails must be distinct after normalization" do
    assert_rejected(ADMIN.merge(VIEWER).merge("USER_EMAIL" => " PRIVATE-ADMIN@EXAMPLE.INVALID "),
      "Seed account emails must be distinct")
  end

  test "development and opted-in test require explicit administrator credentials" do
    message = "ADMIN_EMAIL and ADMIN_PASSWORD must both be configured"
    without_import { assert_no_difference("User.count") { seed({}, environment: "test") } }
    assert_rejected({}, message, environment: "development")
    assert_rejected({ "CHINOOK_DEMO_SEED" => "1" }, message, environment: "test")
    assert_rejected(ADMIN.except("ADMIN_PASSWORD"), message, environment: "development")
    assert_rejected(ADMIN.merge("ADMIN_PASSWORD" => "short"), "ADMIN_PASSWORD must be at least 16 characters", environment: "development")
    assert_rejected(ADMIN.merge(VIEWER.except("USER_EMAIL")), "USER_EMAIL and USER_PASSWORD must both be configured", environment: "development")
    ChinookData.stub(:load!, nil) do
      assert_difference("User.count", 1) { seed(ADMIN, environment: "development") }
      assert_account(ADMIN.fetch("ADMIN_EMAIL"), "admin", ADMIN.fetch("ADMIN_PASSWORD"))
      assert_nil User.find_by(email: VIEWER.fetch("USER_EMAIL"))
      assert_no_difference("User.count") { seed(ADMIN, environment: "development") }
    end
  end

  test "explicit test seed accounts are idempotent and never rotate existing passwords" do
    values = ADMIN.merge(VIEWER)
    ChinookData.stub(:load!, nil) do
      assert_difference("User.count", 2) { seed(values, environment: "test") }
      account = assert_account(ADMIN.fetch("ADMIN_EMAIL"), "admin", ADMIN.fetch("ADMIN_PASSWORD"))
      assert_account(VIEWER.fetch("USER_EMAIL"), "user", VIEWER.fetch("USER_PASSWORD"))
      assert_nil User.find_by(email: "admin@example.com")
      original = account.encrypted_password
      assert_raises(ArgumentError) { seed(values.merge("ADMIN_PASSWORD" => "different-local-password"), environment: "test") }
      assert_equal original, account.reload.encrypted_password
    end
  end

  test "existing accounts are neither promoted nor rotated in production" do
    message = "Existing seed account does not match its configured role or credentials; manage it explicitly"
    viewer = users(:regular_user)
    admin = users(:admin_user)
    original = admin.encrypted_password

    ChinookData.stub(:load!, nil) do
      assert_no_difference("User.count") do
        error = assert_raises(ArgumentError) { seed(ADMIN.merge("ADMIN_EMAIL" => viewer.email)) }
        assert_equal message, error.message
        error = assert_raises(ArgumentError) { seed(ADMIN.merge("ADMIN_EMAIL" => admin.email)) }
        assert_equal message, error.message
      end
    end
    assert_equal "user", viewer.reload.role
    assert_equal original, admin.reload.encrypted_password
  end

  test "production seed imports the catalog and is idempotent" do
    DemoDataReset::DELETE_ORDER.each { |name| name.constantize.delete_all }
    values = ADMIN.merge(VIEWER).merge("ADMIN_EMAIL" => " PRIVATE-ADMIN@EXAMPLE.INVALID ")
    assert_difference("User.count", 2) { seed(values) }
    admin = assert_account(ADMIN.fetch("ADMIN_EMAIL"), "admin", ADMIN.fetch("ADMIN_PASSWORD"))
    assert_account(VIEWER.fetch("USER_EMAIL"), "user", VIEWER.fetch("USER_PASSWORD"))
    assert_nil User.find_by(email: "admin@example.com")
    assert_nil User.find_by(email: "user@example.com")
    models = [Artist, Album, Employee, Customer, Genre, Invoice, MediaType, Playlist, Track, PlaylistTrack, InvoiceLine]
    counts = [275, 347, 8, 59, 25, 412, 5, 18, 3503, 8715, 2240]
    assert_equal counts, models.map(&:count)
    assert_equal "customer-1@example.invalid", Customer.find(1).email
    assert_equal "employee-1@example.invalid", Employee.find(1).email
    assert_nil Customer.find(1).phone
    assert_nil Employee.find(1).fax
    assert_equal "Demo address #{Invoice.find(1).customer_id}", Invoice.find(1).billing_address
    assert_empty ApplicationRecord.connection.select_all("PRAGMA foreign_key_check")
    assert_equal 3503, ApplicationRecord.connection.select_value("SELECT count(*) FROM track_names_fts")

    assert_no_difference("User.count") { seed(values) }
    assert_equal counts, models.map(&:count)
    assert_equal admin.id, User.find_by!(email: ADMIN.fetch("ADMIN_EMAIL")).id
  end

  private

  def seed(values, environment: "production")
    previous = ENV.slice(*SEED_KEYS)
    SEED_KEYS.each { |key| ENV.delete(key) }
    ENV.update(values)
    Rails.stub(:env, ActiveSupport::EnvironmentInquirer.new(environment)) do
      load Rails.root.join("db/seeds.rb")
    end
  ensure
    SEED_KEYS.each { |key| ENV.delete(key) }
    ENV.update(previous)
  end

  def without_import(&block)
    ChinookData.stub(:load!, -> { flunk "Unexpected catalog import" }, &block)
  end

  def assert_rejected(values, message, environment: "production")
    assert_no_difference("User.count") do
      without_import do
        error = assert_raises(ArgumentError) { seed(values, environment: environment) }
        assert_equal message, error.message
      end
    end
  end

  def assert_account(email, role, password)
    account = User.find_by!(email: email)
    assert_equal role, account.role
    assert account.valid_password?(password)
    account
  end
end
