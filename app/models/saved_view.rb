class SavedView < ApplicationRecord
  belongs_to :user

  validates :name, presence: true, length: { maximum: 80 }
  validates :resource, inclusion: { in: WorkspaceCatalog::RESOURCES }
  validates :query_string, length: { maximum: 4000 }
end
