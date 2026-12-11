# Install authorization defaults even when production demo seeding is disabled.
Role.install_defaults!
return unless Rails.env.development? || ENV["CHINOOK_DEMO_SEED"] == "1"

require_relative "chinook_data"

ApplicationRecord.transaction do
  ChinookData.load!

# ============================================================
# Seed Users
# ============================================================
puts "Creating admin user..."
User.find_or_create_by!(email: 'admin@example.com') do |user|
  user.name = 'Admin'
  user.password = 'password123'
  user.password_confirmation = 'password123'
  user.role = 'admin'
end

puts "Creating regular user..."
User.find_or_create_by!(email: 'user@example.com') do |user|
  user.name = 'Regular User'
  user.password = 'password123'
  user.password_confirmation = 'password123'
  user.role = 'user'
end


end
