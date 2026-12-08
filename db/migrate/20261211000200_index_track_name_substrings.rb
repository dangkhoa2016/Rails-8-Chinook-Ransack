class IndexTrackNameSubstrings < ActiveRecord::Migration[7.1]
  def up
    execute <<~SQL
      CREATE VIRTUAL TABLE track_names_fts USING fts5(
        name, content='tracks', content_rowid='id', tokenize='trigram'
      )
    SQL
    execute "INSERT INTO track_names_fts(track_names_fts) VALUES ('rebuild')"

    execute <<~SQL
      CREATE TRIGGER index_track_name_after_insert AFTER INSERT ON tracks BEGIN
        INSERT INTO track_names_fts(rowid, name) VALUES (new.id, new.name);
      END
    SQL
    execute <<~SQL
      CREATE TRIGGER index_track_name_after_delete AFTER DELETE ON tracks BEGIN
        INSERT INTO track_names_fts(track_names_fts, rowid, name) VALUES ('delete', old.id, old.name);
      END
    SQL
    execute <<~SQL
      CREATE TRIGGER index_track_name_after_update AFTER UPDATE OF id, name ON tracks BEGIN
        INSERT INTO track_names_fts(track_names_fts, rowid, name) VALUES ('delete', old.id, old.name);
        INSERT INTO track_names_fts(rowid, name) VALUES (new.id, new.name);
      END
    SQL
  end

  def down
    execute "DROP TRIGGER index_track_name_after_update"
    execute "DROP TRIGGER index_track_name_after_delete"
    execute "DROP TRIGGER index_track_name_after_insert"
    execute "DROP TABLE track_names_fts"
  end
end
