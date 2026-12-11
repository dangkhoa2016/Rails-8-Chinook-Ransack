require "test_helper"

class WorkspaceCardIconsTest < ActionDispatch::IntegrationTest
  test "all entity card indexes use accessible SVG metadata in both languages" do
    sign_in_regular_user
    columns_by_model = {
      Album => %w[artist display_tracks_count],
      Artist => %w[display_albums_count],
      Genre => %w[display_tracks_count],
      MediaType => %w[display_tracks_count],
      Track => %w[artist album genre],
      Playlist => %w[display_tracks_count],
      PlaylistTrack => %w[track],
      Customer => %w[company city country],
      Employee => %w[title city country],
      Invoice => %w[invoice_date customer total],
      InvoiceLine => %w[invoice track unit_price]
    }
    sprite = Nokogiri::XML(Rails.root.join("app/assets/images/icons.svg").read) { |config| config.strict }
    symbols = sprite.xpath("//*[local-name()='symbol']/@id").map(&:value)

    %i[en vi].each do |locale|
      columns_by_model.each do |model, columns|
        get polymorphic_path(model), params: { mode: "card", locale: locale }
        assert_response :success
        card = Nokogiri::HTML(response.body).at_css(".workspace-record")
        assert card, "#{model} #{locale}: missing card"
        assert card.at_css("h2 a"), "#{model} #{locale}: missing record link"
        fields = card.css(".workspace-card-field")
        assert_equal columns, fields.map { |field| field["data-column"] }, "#{model} #{locale}"

        fields.each do |field|
          label = model.human_attribute_name(field["data-column"], locale: locale)
          assert_equal label, field["title"]
          assert_equal "#{label}:", field.at_css(".visually-hidden").text.strip
          assert_equal "true", field.at_css("svg")["aria-hidden"]
          assert_equal label, field.at_css("svg title").text
          href = field.at_css("svg use")["href"]
          assert_match %r{/assets/icons[^/]*\.svg#}, href
          assert_includes symbols, href.split("#").last
          assert field.at_css(".workspace-card-field-value")
        end
      end
    end
  end
end
