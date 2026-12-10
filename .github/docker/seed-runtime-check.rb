require "securerandom"
keys = %w[CHINOOK_DEMO_SEED ADMIN_EMAIL ADMIN_PASSWORD USER_EMAIL USER_PASSWORD]
keys.each { |key| ENV.delete(key) }
def check(label, condition)
  raise "FAIL #{label}" unless condition
  puts "PASS #{label}"
end
def seed
  Rails.application.load_seed
end
def rejected(label)
  begin
    seed
  rescue ArgumentError
    puts "PASS #{label}"
    return
  end
  raise "FAIL #{label}"
end
check("production_boot_without_master_key", Rails.env.production? && ENV["RAILS_MASTER_KEY"].blank? && Rails.application.secret_key_base == ENV["SECRET_KEY_BASE"])
check("fresh_database_no_accounts", User.count.zero? && Artist.count.zero?)
seed
check("default_seed_disabled", User.count.zero? && Artist.count.zero? && Role.count == 3 && Permission.count == 80)
ENV["CHINOOK_DEMO_SEED"] = "1"
rejected("production_missing_admin_pair")
check("missing_pair_no_catalog_mutation", User.count.zero? && Artist.count.zero?)
ENV["ADMIN_EMAIL"] = "owner@example.invalid"
rejected("production_partial_admin_pair")
ENV["ADMIN_PASSWORD"] = SecureRandom.hex(3)
rejected("production_weak_admin_password")
ENV["ADMIN_PASSWORD"] = SecureRandom.hex(24)
ENV["USER_EMAIL"] = "viewer@example.invalid"
rejected("production_partial_viewer_pair")
ENV["USER_PASSWORD"] = SecureRandom.hex(24)
ENV["USER_EMAIL"] = ENV["ADMIN_EMAIL"].upcase
rejected("production_duplicate_normalized_emails")
ENV.delete("USER_EMAIL")
ENV.delete("USER_PASSWORD")
seed
admin = User.find_by!(email: ENV["ADMIN_EMAIL"])
check("private_admin_only", User.count == 1 && admin.admin? && admin.valid_password?(ENV["ADMIN_PASSWORD"]))
check("catalog_exact_counts", [Artist, Album, Track, Genre, MediaType, Playlist, PlaylistTrack, Customer, Employee, Invoice, InvoiceLine].map(&:count) == [275,347,3503,25,5,18,8715,59,8,412,2240])
check("no_public_seed_accounts", !User.exists?(email: ["admin@example.com","user@example.com"]))
seed
check("admin_seed_idempotent", User.count == 1 && User.find_by!(email: ENV["ADMIN_EMAIL"]).id == admin.id)
ENV["USER_EMAIL"] = "viewer@example.invalid"
ENV["USER_PASSWORD"] = SecureRandom.hex(24)
seed
viewer = User.find_by!(email: ENV["USER_EMAIL"])
check("optional_viewer_role_and_password", User.count == 2 && viewer.role == "user" && viewer.valid_password?(ENV["USER_PASSWORD"]))
original = ENV["ADMIN_PASSWORD"]
ENV["ADMIN_PASSWORD"] = SecureRandom.hex(24)
rejected("existing_password_mismatch_rejected")
check("no_implicit_password_rotation", admin.reload.valid_password?(original))
ENV["ADMIN_PASSWORD"] = original
ENV["ADMIN_EMAIL"] = ENV["USER_EMAIL"]
ENV.delete("USER_EMAIL")
ENV.delete("USER_PASSWORD")
rejected("existing_role_collision_rejected")
check("no_role_escalation", viewer.reload.role == "user")
check("foreign_key_integrity", ApplicationRecord.connection.select_all("PRAGMA foreign_key_check").empty?)
check("fts_count", ApplicationRecord.connection.select_value("SELECT count(*) FROM track_names_fts").to_i == 3503)
check("production_password_minimum", User.password_length.min == 12)
ENV.delete("CHINOOK_ALLOW_REGISTRATION")
check("production_registration_disabled", !User.self_registration_enabled?)
ENV["CHINOOK_ALLOW_REGISTRATION"] = "1"
check("production_registration_opt_in", User.self_registration_enabled?)
ENV.delete("CHINOOK_ALLOW_REGISTRATION")
check("production_contacts_anonymized", Customer.find(1).email == "customer-1@example.invalid" &&
  Employee.find(1).email == "employee-1@example.invalid" &&
  Customer.find(1).phone.nil? && Employee.find(1).fax.nil? &&
  Invoice.find(1).billing_address == "Demo address #{Invoice.find(1).customer_id}")
ENV["CHINOOK_DEMO_RESET"] = "1"
DemoDataReset.call(actor: admin)
check("production_reset_anonymized", Customer.find(1).email == "customer-1@example.invalid" &&
  Employee.find(1).email == "employee-1@example.invalid" && User.count == 2 && Track.count == 3503)
ENV.delete("CHINOOK_DEMO_RESET")
puts "SEED_RUNTIME_ACCEPTANCE_PASS"
