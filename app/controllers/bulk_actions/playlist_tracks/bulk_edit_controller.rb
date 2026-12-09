class BulkActions::PlaylistTracks::BulkEditController < BulkActions::BulkEditController
  private

  def persist_bulk_edits(records, attributes)
    associations = {}
    associations[:playlist] = Playlist.find_by(id: attributes["playlist_id"]) if attributes.key?("playlist_id")
    associations[:track] = Track.find_by(id: attributes["track_id"]) if attributes.key?("track_id")

    records.each do |record|
      record.assign_attributes(associations)
      record.save!(context: :bulk_membership_update)
    rescue ActiveRecord::RecordNotUnique
      record.errors.add(:track_id, "already exists in this playlist")
      raise ActiveRecord::RecordInvalid.new(record)
    end
  end
end
