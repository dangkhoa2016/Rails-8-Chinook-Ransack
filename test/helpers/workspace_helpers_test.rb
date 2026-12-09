require "test_helper"

class WorkspaceHelpersTest < ActionView::TestCase
  tests WorkspaceHelper
  include DisplayHelper
  include FormHelper
  include NavMenuHelper
  include TableHelper
  include Tools::FiltersHelper

  test "navigation marks the catalog menu active and preserves filters when switching language" do
    request.path_parameters = { controller: "albums", action: "index" }
    request.env["QUERY_STRING"] = "q=Metallica&locale=en"

    music_menu = nav_menus.fetch(:"nav.music")
    assert is_menu_active(music_menu)
    assert_not is_menu_active(nav_menus.fetch(:"nav.store"))
    assert_equal albums_path, get_url("albums_path")
    assert_equal "#", get_url("missing_route_path")

    language_path = URI.parse(get_url("language_path_vi"))
    assert_equal albums_path, language_path.path
    assert_equal({ "q" => "Metallica", "locale" => "vi" }, Rack::Utils.parse_nested_query(language_path.query))
  end

  test "sort links preserve filters, reset the current page, and toggle direction" do
    view.extend(Sortable)
    view.define_singleton_method(:controller_name) { "invoice_lines" }
    view.define_singleton_method(:sortable_columns) { %w[track total_price] }
    active_sort = ActionController::Parameters.new(sort: "track", direction: "asc")
    view.define_singleton_method(:params) { active_sort }
    request.env["QUERY_STRING"] = "q=Smith&page=3&sort=track&direction=asc"

    track_link = Nokogiri::HTML.fragment(view.build_sort_link("track")).at_css("a.sort-link")
    assert_equal({ "q" => "Smith", "sort" => "track", "direction" => "desc" },
      Rack::Utils.parse_nested_query(URI.parse(track_link["href"]).query))
    assert track_link.at_css(".bi-caret-down-fill")

    price_link = Nokogiri::HTML.fragment(view.build_sort_link("total_price", InvoiceLine)).at_css("a.sort-link")
    assert_equal({ "q" => "Smith", "sort" => "total_price", "direction" => "asc" },
      Rack::Utils.parse_nested_query(URI.parse(price_link["href"]).query))
    assert price_link.at_css(".bi-arrows-vertical")

    descending_view = ActionView::Base.empty
    descending_view.extend(TableHelper, Sortable)
    descending_view.define_singleton_method(:params) { { direction: "desc" } }
    assert_includes descending_view.sort_arrow(true, "asc"), "bi-caret-up-fill"
  end

  test "workspace dates and missing associations have readable display values" do
    employee = employees(:general_manager)
    assert_equal I18n.l(Date.new(1962, 2, 18), format: :short), workspace_value(employee, "birth_date")
    assert_equal "—", workspace_value(employee, "reporting_to")
    assert_equal "No association", render_association(nil)
    assert_equal "Unknown Column", get_label("unknown_column", nil)
  end

  test "display settings resolve the model for a scoped relation" do
    assert_equal Album, get_model_class(Album.where(artist: artists(:metallica)))
  end

  test "form field helper honors a custom editor and handles missing arguments" do
    record = albums(:black_album)
    context = view
    context.define_singleton_method(:render_title_form_field) { |builder| builder.text_area(:title, rows: 3) }
    builder = ActionView::Helpers::FormBuilder.new("album", record, context, {})

    assert_nil context.form_field_for
    field = Nokogiri::HTML.fragment(context.form_field_for(form: builder, record: record, column: "title"))
    assert field.at_css("label[for='album_title']")
    editor = field.at_css("textarea[name='album[title]'][rows='3']")
    assert_equal "Black Album", editor.text.strip
  end

  test "filter helpers handle a missing or unsupported resource" do
    assert_equal "", get_index_url_for_model(nil)
    assert_equal "#", get_index_url_for_model("MissingResource", format: :json)
    assert_equal "", search_fields_for_select(nil)
    assert_nil search_fields_for_select("MissingResource")
    assert_equal "", filter_templates_for_select(nil)
    assert_nil filter_templates_for_select("MissingResource")
    assert_empty get_filters_for_form("name", "MissingResource")
    assert_empty get_filters_for_form("name", nil)
    assert_empty generate_select_options([])
  end

  test "model labels preserve singular and plural grammar in each locale" do
    I18n.with_locale(:en) do
      assert_equal "Artist", Artist.model_name.human
      assert_equal "Artists", workspace_model_label(Artist)
      assert_equal "Playlist track", PlaylistTrack.model_name.human
      assert_equal "Playlist tracks", workspace_model_label(PlaylistTrack)
      assert_equal "1 record", I18n.t("base.record_count", count: 1)
      assert_equal "2 records", I18n.t("base.record_count", count: 2)
    end
    I18n.with_locale(:vi) do
      assert_equal "Nghệ sĩ", Artist.model_name.human
      assert_equal "Nghệ sĩ", workspace_model_label(Artist)
      assert_equal "Bài hát trong danh sách phát", PlaylistTrack.model_name.human
      assert_equal "Bài hát trong danh sách phát", workspace_model_label(PlaylistTrack)
      assert_equal "1 bản ghi", I18n.t("base.record_count", count: 1)
      assert_equal "2 bản ghi", I18n.t("base.record_count", count: 2)
    end
  end

end
