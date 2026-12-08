class AddWorkspaceViewsAndAudit < ActiveRecord::Migration[7.1]
  def change
    create_table :saved_views do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.string :name, null: false
      t.string :resource, null: false
      t.text :query_string, null: false, default: ""
      t.timestamps
    end

    create_table :audit_events do |t|
      t.references :user, foreign_key: { on_delete: :nullify }
      t.string :action, null: false
      t.string :resource_type, null: false
      t.integer :resource_id, null: false
      t.json :changed_fields, null: false, default: []
      t.timestamps
      t.index [:resource_type, :resource_id]
    end
  end
end
