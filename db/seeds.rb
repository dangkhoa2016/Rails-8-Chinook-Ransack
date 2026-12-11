# Install authorization defaults even when production demo seeding is disabled.
Role.install_defaults!
return unless Rails.env.development? || ENV["CHINOOK_DEMO_SEED"] == "1"

require_relative "chinook_data"

accounts = [
  ["ADMIN", "Admin", "admin"],
  ["USER", "Regular User", "user"]
].filter_map do |prefix, name, role|
  email = ENV["#{prefix}_EMAIL"]
  password = ENV["#{prefix}_PASSWORD"]

  next if role == "user" && email.nil? && password.nil?

  if email.blank? || password.blank?
    raise ArgumentError, "#{prefix}_EMAIL and #{prefix}_PASSWORD must both be configured"
  end

  if password.length < 16
    raise ArgumentError, "#{prefix}_PASSWORD must be at least 16 characters"
  end

  [email.strip.downcase, password, name, role]
end

if accounts.map(&:first).uniq.size != accounts.size
  raise ArgumentError, "Seed account emails must be distinct"
end

ApplicationRecord.transaction do
  ChinookData.load!

  accounts.each do |email, password, name, role|
    account = User.find_or_initialize_by(email: email)

    if account.new_record?
      account.assign_attributes(name: name, role: role, password: password, password_confirmation: password)
      account.save!
    elsif account.role != role || !account.valid_password?(password)
      raise ArgumentError, "Existing seed account does not match its configured role or credentials; manage it explicitly"
    end
  end
end
