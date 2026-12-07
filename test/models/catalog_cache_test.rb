require "test_helper"
require "minitest/mock"

class CatalogCacheTest < ActiveSupport::TestCase
  test "cached album choices match the title, apply the limit and refresh when an album changes" do
    Rails.stub(:cache, ActiveSupport::Cache::MemoryStore.new) do
      album = albums(:black_album)
      assert_equal [{ value: album.id, label: "Black Album" }],
        Album.cached_for_select(keyword: "Black Album")
      assert_equal 1, Album.cached_for_select(limit: 1).size
      assert_equal 4, Album.cached_count
      extra = Album.create!(title: "Unlinked Album", artist: artists(:metallica))
      assert_equal 5, Album.cached_count

      album.update!(title: "Renamed Album")
      assert_empty Album.cached_for_select(keyword: "Black Album")
      assert_equal [{ value: album.id, label: "Renamed Album" }],
        Album.cached_for_select(keyword: "Renamed Album")

      extra.destroy!
      assert_equal 4, Album.cached_count
    end
  end
end
