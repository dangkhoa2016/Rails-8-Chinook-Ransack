require "test_helper"

class WorkspaceFilterTemplatesTest < ActionDispatch::IntegrationTest
  setup { sign_in_regular_user }

  %w[Album Artist Customer Employee Genre Invoice InvoiceLine MediaType Playlist PlaylistTrack Track].each do |resource|
    test "#{resource} filter fields advertised in the workspace render form inputs" do
      service = Search.const_get(resource)
      fields = service.search_fields.flat_map(&:last).reject { |field| field[:show] == false }
      names = fields.pluck(:name)

      get tools_filters_path, params: { model: resource, name: names.join(","), target: "#advanced-filters" }
      assert_response :success
      fragment = Nokogiri::HTML.fragment(response.body)
      assert_equal "before", fragment.at_css("turbo-stream")["action"]

      fields.each do |field|
        name = field.fetch(:name)
        inputs = fragment.css("[data-field-name='#{name}'] [name]").map { |input| input["name"] }
        expected = field.fetch(:type).start_with?("range_") ? ["#{name}_from", "#{name}_to"] : [name]
        assert expected.all? { |input| inputs.include?(input) || inputs.include?("#{input}[]") },
          "#{resource} filter form is missing #{name}"
      end
    end

    test "#{resource} filter presets render selected values in the workspace" do
      service = Search.const_get(resource)
      templates = service.filter_templates.map { |template| template.fetch(:name) }

      templates.each do |template|
        get tools_filters_path, params: {
          model: resource, template: template, target: "#advanced-filters"
        }

        assert_response :success, "#{resource} preset #{template}"
        assert Nokogiri::HTML.fragment(response.body).at_css("turbo-stream template [name]"),
          "#{resource} preset #{template} does not render a filter"
      end
    end
  end

  test "the date preset populates the named filter with today's date" do
    travel_to Time.zone.local(2025, 2, 11, 13) do
      get tools_filters_path, params: {
        model: "Track", template: "created_at_today", target: "#advanced-filters"
      }

      assert_response :success
      fragment = Nokogiri::HTML.fragment(response.body)
      %w[from to].each do |bound|
        assert fragment.at_css("[name='created_at_between_#{bound}'][value='2025-02-11']"), response.body
      end
    end
  end

  test "an empty or unknown filter delivers no fields" do
    get tools_filters_path
    assert_response :success
    assert_empty response.body

    get tools_filters_path, params: { model: "MissingResource", template: "created_at_today", target: "#advanced-filters" }
    assert_response :success
    assert_nil Nokogiri::HTML.fragment(response.body).at_css("turbo-stream template [name]")
  end
end
