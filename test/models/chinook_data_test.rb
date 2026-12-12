require "test_helper"
require_relative "../../db/chinook_data"

class ChinookDataTest < ActiveSupport::TestCase
  test "the sample dataset preserves relationships and can be imported twice" do
    DemoDataReset::DELETE_ORDER.each { |name| name.constantize.delete_all }
    ChinookData.load!
    models = [Artist, Album, Employee, Customer, Genre, Invoice, MediaType, Playlist, Track, PlaylistTrack, InvoiceLine]
    assert_equal [275, 347, 8, 59, 25, 412, 5, 18, 3503, 8715, 2240], models.map(&:count)
    assert_equal "AC/DC", Artist.find(1).name
    assert_empty ApplicationRecord.connection.select_all("PRAGMA foreign_key_check")
    assert_equal 3503, ApplicationRecord.connection.select_value("SELECT count(*) FROM track_names_fts")
    Artist.find(1).update!(name: "Keep existing value")
    ChinookData.load!
    assert_equal "Keep existing value", Artist.find(1).name
    assert_equal [275, 347, 8, 59, 25, 412, 5, 18, 3503, 8715, 2240], models.map(&:count)
  end
end
