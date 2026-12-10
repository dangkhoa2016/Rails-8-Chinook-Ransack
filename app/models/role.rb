class Role < ApplicationRecord
  BUILT_IN_KEYS = %w[admin user editor].freeze

  has_many :users, foreign_key: :role, primary_key: :key, inverse_of: :access_role, dependent: :restrict_with_error
  has_many :role_permissions, dependent: :destroy
  has_many :permissions, through: :role_permissions

  validates :key, presence: true, uniqueness: true, format: { with: /\A[a-z][a-z0-9_]*\z/ }, length: { maximum: 50 }
  validates :name, presence: true, length: { maximum: 100 }
  validates :description, length: { maximum: 500 }
  validate :immutable_key, on: :update
  before_destroy :protect_builtin, prepend: true

  def allows?(permission_key)
    return false unless Permission::KEYS.include?(permission_key)
    return true if key == "admin" || Permission::PUBLIC_KEYS.include?(permission_key)
    return false unless Permission::WRITE_KEYS.include?(permission_key)

    permissions.any? { |permission| permission.key == permission_key }
  end

  def fixed_access?
    key == "admin"
  end

  def self.install_defaults!
    transaction do
      Permission::KEYS.each { |key| Permission.find_or_create_by!(key: key) }
      { "admin" => "Administrator", "user" => "Viewer", "editor" => "Editor" }.each do |key, name|
        role = find_or_initialize_by(key: key)
        next if role.persisted?

        role.name = name
        role.save!
        role.permissions = Permission.where(key: Permission.editor_keys) if key == "editor"
      end
    end
  end

  private

  def immutable_key
    errors.add(:key, :invalid) if will_save_change_to_key?
  end

  def protect_builtin
    return unless key_in_database.in?(BUILT_IN_KEYS)

    errors.add(:base, :invalid)
    throw :abort
  end
end
