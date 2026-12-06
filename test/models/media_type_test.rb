require "test_helper"

class MediaTypeTest < ActiveSupport::TestCase
  test "a media type needs a name" do
    media_type = MediaType.new(name: "  ")

    assert_not media_type.valid?
    assert media_type.errors.of_kind?(:name, :blank)
  end

  test "the display label and track count reflect the media type" do
    media_type = media_types(:mpeg)

    assert_equal "MPEG audio file", media_type.to_s
    assert_equal 5, media_type.display_tracks_count
    assert_equal 0, media_types(:flac).display_tracks_count

    media_type.tracks_count = 0
    assert_equal 0, media_type.display_tracks_count
  end
end
