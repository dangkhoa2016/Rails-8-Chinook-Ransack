require "test_helper"

class RelatedPaginationTest < ActionDispatch::IntegrationTest
  test "related collections paginate on the detail route without losing their scope" do
    sign_in_admin
    album = albums(:black_album)
    artist = artists(:metallica)
    playlist = playlists(:metal_hits)
    customer = customers(:john_doe)
    invoice = invoices(:invoice_one)
    genre = genres(:metal)
    media_type = media_types(:mpeg)

    15.times do |index|
      track = tracks(:enter_sandman).dup
      track.update!(name: format("Related track %02d", index), album: album)
      PlaylistTrack.create!(playlist: playlist, track: track)
      Album.create!(artist: artist, title: format("Related album %02d", index))
      customer.invoices.create!(invoice.attributes.except("id", "created_at", "updated_at"))
      invoice.invoice_lines.create!(track: track, unit_price: 0.99, quantity: 1)
    end

    {
      playlist => playlist.tracks.order(:name, :id),
      album => album.tracks.order(:name, :id),
      artist => artist.albums.order(:title, :id),
      customer => customer.invoices.order(invoice_date: :desc, id: :desc),
      invoice => invoice.invoice_lines.order(:id),
      genre => genre.tracks.order(:name, :id),
      media_type => media_type.tracks.order(:name, :id)
    }.each do |parent, relation|
      path = polymorphic_path(parent)
      expected = relation.to_a
      get path, headers: { "Accept" => "text/vnd.turbo-stream.html, text/html" }
      assert_response :success
      assert_equal "text/html", response.media_type
      assert_select "#workspace-record-detail"
      assert_related_rows(expected.first(10))
      %w[en vi].each do |locale|
        get path, params: { locale: locale, per_page: 10 }
        assert_response :success
        assert_related_rows(expected.first(10))
        assert_select ".workspace-related .pagy-bootstrap .previous.disabled svg"
        next_link = css_select(".workspace-related .pagy-bootstrap .next a[href]").first
        assert next_link
        assert_equal "true", next_link["data-turbo-stream"]
        uri = URI.parse(next_link["href"])
        assert_equal path, uri.path
        assert_equal locale, Rack::Utils.parse_nested_query(uri.query)["locale"]
        get next_link["href"], headers: { "Accept" => "text/vnd.turbo-stream.html" }
        assert_response :success
        assert_equal "text/vnd.turbo-stream.html", response.media_type
        assert_select "turbo-stream[action='update'][target='#{ActionView::RecordIdentifier.dom_id(parent, :related)}']", count: 1
        assert_select "turbo-stream template .workspace-table tbody tr", count: expected.drop(10).size
        stream_paths = css_select("turbo-stream template .workspace-table tbody tr td:first-child a").map { |link| URI.parse(link["href"]).path }
        assert_equal expected.drop(10).map { |record| polymorphic_path(record) }, stream_paths
        assert_select "turbo-stream template .pagy-bootstrap [aria-current='page']", text: "2"
        assert_select "turbo-stream template .pagy-bootstrap .previous a[data-turbo-stream='true']"
        assert_select "#workspace-record-detail", count: 0

        get next_link["href"]
        assert_response :success
        assert_related_rows(expected.drop(10))
        assert_select ".workspace-related .pagy-bootstrap [aria-current='page']", text: "2"
        assert_select ".workspace-related .pagy-bootstrap .next.disabled svg"
      end
      get path, params: { locale: "vi", per_page: 10, page: 999 }
      assert_response :redirect
      assert_equal "2", Rack::Utils.parse_nested_query(URI.parse(response.location).query)["page"]
      follow_redirect!
      assert_related_rows(expected.drop(10))
      get path, params: { locale: "vi", per_page: 10, page: 999 }, headers: { "Accept" => "text/vnd.turbo-stream.html" }
      assert_response :redirect
      follow_redirect!(headers: { "Accept" => "text/vnd.turbo-stream.html" })
      assert_response :success
      assert_select "turbo-stream[action='update'] template .pagy-bootstrap [aria-current='page']", text: "2"

      get polymorphic_path(parent, format: :json), params: { page: 999 }
      assert_response :success
    end
  end

  test "empty and single page related collections do not show unnecessary pagination" do
    sign_in_regular_user
    get playlist_path(playlists(:empty_playlist))
    assert_response :success
    assert_select ".workspace-related .workspace-empty"
    assert_select ".workspace-related .pagy-bootstrap", count: 0
    get album_path(albums(:black_album)), params: { per_page: 15 }
    assert_response :success
    assert_related_rows(albums(:black_album).tracks.order(:name, :id).to_a)
    assert_select ".workspace-related .pagy-bootstrap", count: 0
  end

  test "genre and media type browse links retain their association filter" do
    sign_in_regular_user
    other_track = tracks(:enter_sandman).dup
    other_track.update!(name: "Unrelated audio", genre: genres(:jazz), media_type: media_types(:flac))
    {
      genres(:metal) => "genre_ids",
      media_types(:mpeg) => "media_type_ids"
    }.each do |parent, filter|
      get polymorphic_path(parent)
      assert_response :success
      assert_related_rows(parent.tracks.order(:name, :id).to_a)
      link = css_select(".workspace-related .workspace-title a[href]").first
      assert link
      uri = URI.parse(link["href"])
      assert_equal tracks_path, uri.path
      assert_equal [parent.id.to_s], Rack::Utils.parse_nested_query(uri.query)[filter]
      get link["href"], params: { mode: "table", per_page: 10 }
      assert_response :success
      paths = css_select(".workspace-table tbody tr td[data-column='name'] a").map { |item| URI.parse(item["href"]).path }
      assert_equal parent.tracks.map { |track| track_path(track) }.sort, paths.sort
    end
    [genres(:jazz), media_types(:flac)].each do |parent|
      get polymorphic_path(parent)
      assert_response :success
      assert_related_rows([other_track])
      assert_select ".workspace-related .pagy-bootstrap", count: 0
    end
    [Genre.create!(name: "Empty genre"), MediaType.create!(name: "Empty format")].each do |parent|
      get polymorphic_path(parent)
      assert_response :success
      assert_select ".workspace-related .workspace-empty"
      assert_select ".workspace-related .pagy-bootstrap", count: 0
    end
  end

  private

  def assert_related_rows(records)
    assert_select ".workspace-related .workspace-table tbody tr", count: records.size
    paths = css_select(".workspace-related .workspace-table tbody tr td:first-child a").map { |link| URI.parse(link["href"]).path }
    assert_equal records.map { |record| polymorphic_path(record) }, paths
  end
end
