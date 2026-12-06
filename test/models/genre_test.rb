require "test_helper"

class GenreTest < ActiveSupport::TestCase
  test "a genre needs a name" do
    genre = Genre.new(name: "  ")

    assert_not genre.valid?
    assert genre.errors.of_kind?(:name, :blank)
  end

  test "the genre label and track count match the categorized catalog tracks" do
    genre = genres(:metal)

    assert_equal "Metal", genre.to_s
    assert_equal 3, genre.display_tracks_count
    assert_equal 0, genres(:jazz).display_tracks_count

    genre.tracks_count = 0
    assert_equal 0, genre.display_tracks_count
  end
end
