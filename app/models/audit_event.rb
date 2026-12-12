class AuditEvent < ApplicationRecord
  belongs_to :user, optional: true

  scope :recent, -> { order(created_at: :desc, id: :desc) }
  scope :for_account, ->(account) {
    where(user_id: account.id).or(where(resource_type: "User", resource_id: account.id))
  }
end
