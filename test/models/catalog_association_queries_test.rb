require "test_helper"

class CatalogAssociationQueriesTest < ActiveSupport::TestCase
  test "nested searches follow the public catalog associations" do
    assert_equal [artists(:metallica).id], Artist.ransack(albums_title_cont: "Black Album").result.ids
    assert_equal [genres(:metal).id], Genre.ransack(tracks_name_cont: "Sandman").result.ids
    assert_equal [media_types(:mpeg).id], MediaType.ransack(tracks_name_cont: "Sandman").result.ids
    assert_equal [playlists(:metal_hits).id], Playlist.ransack(tracks_name_cont: "Sandman").result.ids
    assert_equal [playlist_tracks(:pt_enter_sandman).id, playlist_tracks(:pt_nothing_else).id].sort,
      PlaylistTrack.ransack(playlist_name_cont: "Metal Hits").result.ids.sort
  end

  test "the authorized catalog scope preserves prior relation constraints" do
    selected = albums(:black_album)
    scope = ApplicationPolicy::Scope.new(users(:regular_user), Album.where(title: selected.title))

    assert_equal [selected.id], scope.resolve.ids
  end
end
