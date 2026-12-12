class RolePermission < ApplicationRecord
  belongs_to :role
  belongs_to :permission

  validates :permission_id, uniqueness: { scope: :role_id }
  validate :assignable_permission

  private

  def assignable_permission
    return if role && !role.fixed_access? && permission && Permission::GRANT_KEYS.include?(permission.key)

    errors.add(:permission, :invalid)
  end
end
