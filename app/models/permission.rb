class Permission < ApplicationRecord
  ACTIONS = %w[create update destroy bulk_update bulk_destroy].freeze
  WRITE_KEYS = WorkspaceCatalog::RESOURCES.product(ACTIONS).map { |resource, action| "#{resource}.#{action}" }.freeze
  REPORT_KEYS = %w[reports.overview reports.sales reports.customers reports.music reports.employees reports.export].freeze
  GRANT_KEYS = (WRITE_KEYS + REPORT_KEYS).freeze
  FIXED_KEYS = (WorkspaceCatalog::RESOURCES.map { |resource| "#{resource}.read" } +
    %w[workspace.export workspace.saved_views users.manage roles.manage permissions.manage audit_events.read demo_data.reset reports.administration]).freeze
  PUBLIC_KEYS = (WorkspaceCatalog::RESOURCES.map { |resource| "#{resource}.read" } + %w[workspace.export workspace.saved_views]).freeze
  KEYS = (GRANT_KEYS + FIXED_KEYS).freeze

  has_many :role_permissions, dependent: :restrict_with_error
  has_many :roles, through: :role_permissions

  validates :key, inclusion: { in: KEYS }, uniqueness: true

  def self.editor_keys
    WRITE_KEYS.select { |key| key.end_with?(".create", ".update", ".bulk_update") }
  end
end
