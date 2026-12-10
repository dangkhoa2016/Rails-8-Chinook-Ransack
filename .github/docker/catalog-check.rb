require Rails.root.join("db/chinook_data")
ApplicationRecord.transaction { ChinookData.load! }
raise "Track count mismatch" unless Track.count == 3503
connection = ActiveRecord::Base.connection
fts_ids = connection.select_values("SELECT rowid FROM track_names_fts WHERE track_names_fts MATCH 'love' ORDER BY rowid").map(&:to_i)
ransack_ids = Track.ransack(name_cont: "love").result.order(:id).pluck(:id)
raise "FTS/Ransack mismatch" unless fts_ids.any? && fts_ids == ransack_ids
raise "SQLite integrity failure" unless connection.select_value("PRAGMA integrity_check") == "ok"
puts "TRACK_COUNT_PASS #{Track.count}"
puts "FTS_RANSACK_PARITY_PASS #{fts_ids.size}"
puts "SQLITE_INTEGRITY_PASS"
raise "Foreign key integrity failure" unless connection.select_all("PRAGMA foreign_key_check").empty?
raise "Employee manager foreign key missing" unless connection.select_all("PRAGMA foreign_key_list(employees)").any? { |row| row["table"] == "employees" && row["from"] == "reports_to" && row["to"] == "id" }
puts "EMPLOYEE_MANAGER_FK_PASS"
