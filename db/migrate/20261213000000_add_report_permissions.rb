class AddReportPermissions < ActiveRecord::Migration[8.1]
  KEYS = %w[reports.overview reports.sales reports.customers reports.music reports.employees reports.export reports.administration].freeze

  def up
    permissions = Class.new(ActiveRecord::Base) { self.table_name = "permissions" }
    KEYS.each { |key| permissions.find_or_create_by!(key: key) }
  end

  def down
    permissions = Class.new(ActiveRecord::Base) { self.table_name = "permissions" }
    grants = Class.new(ActiveRecord::Base) { self.table_name = "role_permissions" }
    ids = permissions.where(key: KEYS).pluck(:id)
    grants.where(permission_id: ids).delete_all
    permissions.where(id: ids).delete_all
  end
end
