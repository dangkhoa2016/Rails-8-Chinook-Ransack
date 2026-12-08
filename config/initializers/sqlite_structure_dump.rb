require "active_record/tasks/sqlite_database_tasks"

module SqliteStructureDump
  def structure_dump(filename, extra_flags)
    super

    # SQLite creates these tables itself when loading the rest of the schema.
    internal_tables = /^CREATE TABLE (?:sqlite_sequence\(|IF NOT EXISTS 'track_names_fts_(?:data|idx|docsize|config)'\().*\n/
    File.binwrite(filename, File.binread(filename).gsub(internal_tables, ""))
  end
end

ActiveRecord::Tasks::SQLiteDatabaseTasks.prepend(SqliteStructureDump)
