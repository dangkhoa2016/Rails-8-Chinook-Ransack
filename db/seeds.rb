require "csv"

# Chinook relationships refer to the original row IDs.
return unless Rails.env.development? || ENV['CHINOOK_DEMO_SEED'] == '1'

ApplicationRecord.transaction do
%w[Artist Album Employee Customer Genre Invoice MediaType Playlist Track PlaylistTrack InvoiceLine].each do |name|
  model = name.constantize
  path = File.join(__dir__, "data", "#{model.table_name}.csv")
  CSV.foreach(path, headers: true).each_slice(400) do |batch|
    model.insert_all(batch.map(&:to_h), unique_by: :id, returning: false)
  end
end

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
