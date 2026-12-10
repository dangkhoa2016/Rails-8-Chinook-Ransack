class AddSessionRevisionToUsers < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def up
    add_column :users, :session_revision, :string, null: false, default: ""
  end

  def down
    connection.disable_referential_integrity do
      connection.transaction do
        remove_column :users, :session_revision
        raise ActiveRecord::MigrationError, "Foreign key integrity check failed" if connection.select_all("PRAGMA foreign_key_check").any?
      end
    end
  end
end
