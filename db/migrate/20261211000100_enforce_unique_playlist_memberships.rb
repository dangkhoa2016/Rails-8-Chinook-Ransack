class EnforceUniquePlaylistMemberships < ActiveRecord::Migration[7.1]
  def up
    remove_index :playlist_tracks, [:playlist_id, :track_id]
    add_index :playlist_tracks, [:playlist_id, :track_id], unique: true
  end

  def down
    remove_index :playlist_tracks, [:playlist_id, :track_id]
    add_index :playlist_tracks, [:playlist_id, :track_id]
  end
end
