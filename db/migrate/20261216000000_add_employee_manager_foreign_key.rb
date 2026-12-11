class AddEmployeeManagerForeignKey < ActiveRecord::Migration[8.1]
  def up
    orphans = select_value(<<~SQL).to_i
      SELECT COUNT(*) FROM employees AS staff
      LEFT JOIN employees AS manager ON manager.id = staff.reports_to
      WHERE staff.reports_to IS NOT NULL AND manager.id IS NULL
    SQL
    raise ActiveRecord::MigrationError, "Resolve orphan employee manager references before migrating" if orphans.positive?

    add_foreign_key :employees, :employees, column: :reports_to, deferrable: :deferred
  end

  def down
    remove_foreign_key :employees, column: :reports_to
  end
end
