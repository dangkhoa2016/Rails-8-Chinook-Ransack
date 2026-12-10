class CreateRolePermissions < ActiveRecord::Migration[8.1]
  # SQLite must disable foreign keys outside a transaction before rebuilding users.
  # Otherwise ON DELETE CASCADE/SET NULL can erase saved views and audit actors.
  disable_ddl_transaction!

  def up
    preserve_references do
      create_access_tables
    end
  end

  def down
    preserve_references do
      execute "UPDATE users SET role = 'user' WHERE role NOT IN ('admin', 'user')"
      remove_foreign_key :users, :roles
      drop_table :role_permissions
      drop_table :permissions
      drop_table :roles
    end
  end

  private

  def preserve_references
    connection.disable_referential_integrity do
      connection.transaction do
        yield
        raise ActiveRecord::MigrationError, "Foreign key integrity check failed" if connection.select_all("PRAGMA foreign_key_check").any?
      end
    end
  end

  def create_access_tables
    create_table :roles do |t|
      t.string :key, null: false
      t.string :name, null: false
      t.string :description
      t.timestamps
      t.index :key, unique: true
    end
    create_table :permissions do |t|
      t.string :key, null: false
      t.timestamps
      t.index :key, unique: true
    end
    create_table :role_permissions do |t|
      t.references :role, null: false, foreign_key: true
      t.references :permission, null: false, foreign_key: true
      t.timestamps
      t.index [:role_id, :permission_id], unique: true
    end

    roles = Class.new(ActiveRecord::Base) { self.table_name = "roles" }
    permissions = Class.new(ActiveRecord::Base) { self.table_name = "permissions" }
    grants = Class.new(ActiveRecord::Base) { self.table_name = "role_permissions" }
    { "admin" => "Administrator", "user" => "Viewer", "editor" => "Editor" }.each do |key, name|
      roles.create!(key: key, name: name)
    end
    resources = %w[albums artists tracks genres media_types playlists playlist_tracks customers employees invoices invoice_lines]
    keys = resources.product(%w[read create update destroy bulk_update bulk_destroy]).map { |resource, action| "#{resource}.#{action}" }
    keys += %w[workspace.export workspace.saved_views users.manage roles.manage permissions.manage audit_events.read demo_data.reset]
    editor_id = roles.find_by!(key: "editor").id
    keys.each do |key|
      permission = permissions.create!(key: key)
      if key.end_with?(".create", ".update", ".bulk_update")
        grants.create!(role_id: editor_id, permission_id: permission.id)
      end
    end
    add_foreign_key :users, :roles, column: :role, primary_key: :key
  end

end
