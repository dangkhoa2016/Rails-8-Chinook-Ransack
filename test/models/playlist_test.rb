require "test_helper"

class PlaylistTest < ActiveSupport::TestCase
  test "a playlist needs a name" do
    playlist = Playlist.new(name: "  ")

    assert_not playlist.valid?
    assert playlist.errors.of_kind?(:name, :blank)
  end

  test "the track count reflects changes to playlist membership" do
    playlist = playlists(:empty_playlist)

    assert_equal "Empty Playlist", playlist.to_s
    assert_equal 0, playlist.display_tracks_count

    playlist.playlist_tracks.create!(track: tracks(:enter_sandman))
    assert_equal 1, playlist.display_tracks_count

    playlist.tracks_count = 0
    assert_equal 0, playlist.display_tracks_count
  end

  test "a track can belong to several playlists without leaking into unrelated playlists" do
    track = tracks(:enter_sandman)
    empty_playlist = playlists(:empty_playlist)
    empty_playlist.playlist_tracks.create!(track: track)

    assert_equal [track.id], empty_playlist.tracks.ids
    assert_includes playlists(:metal_hits).tracks.ids, track.id
    assert_not_includes playlists(:rock_classics).tracks.ids, track.id
  end
end
