require "test_helper"
require "csv"

class WorkspaceQueryContractsTest < ActionDispatch::IntegrationTest
  setup { sign_in_regular_user }

  {
    albums: ["black album", :black_album, "Black Album"],
    artists: ["metal", :metallica, "Metallica"],
    customers: ["doe", :john_doe, "John Doe"],
    employees: ["peacock", :sales_agent, "Jane Peacock"],
    genres: ["jaz", :jazz, "Jazz"],
    media_types: ["flac", :flac, "FLAC audio file"],
    playlists: ["class", :rock_classics, "Rock Classics"],
    tracks: ["jimmy", :stairway_to_heaven, "Stairway to Heaven"]
  }.each do |resource, (keyword, fixture, label)|
    test "the #{resource} picker returns only matching record IDs and labels" do
      path = public_send("json_list_for_select_element_#{resource}_path")
      record = public_send(resource, fixture)

      get path, params: { keyword: keyword }
      assert_response :success
      assert_equal [{ "value" => record.id, "label" => label }], response.parsed_body

      get path, params: { keyword: "no matching catalog record" }
      assert_response :success
      assert_empty response.parsed_body
    end
  end

  test "invoice pickers find purchases by customer and invoice lines by ID" do
    invoice = invoices(:invoice_one)
    line = invoice_lines(:line_one)

    get json_list_for_select_element_invoices_path, params: { keyword: "Doe" }
    assert_response :success
    assert_equal [{ "value" => invoice.id, "label" => "ID: #{invoice.id} - By: John Doe" }],
      response.parsed_body

    get json_list_for_select_element_invoice_lines_path, params: { keyword: line.id }
    assert_response :success
    assert_equal [{ "value" => line.id, "label" => "ID: #{line.id} - By: John Doe" }],
      response.parsed_body

    get json_list_for_select_element_invoice_lines_path, params: { keyword: "Smith" }
    assert_response :success
    assert_equal [invoice_lines(:line_three).id], response.parsed_body.pluck("value")
  end

  {
    artists: ["Unknown", [:no_albums_artist]],
    customers: ["Oak Ave", [:jane_smith]],
    employees: ["Peacock", [:sales_agent]],
    genres: ["Jazz", [:jazz]],
    invoice_lines: ["Stairway", [:line_three]],
    invoices: ["Smith", [:invoice_two]],
    media_types: ["FLAC", [:flac]],
    playlist_tracks: ["Sandman", [:pt_enter_sandman]],
    playlists: ["Classics", [:rock_classics]]
  }.each do |resource, (keyword, matches)|
    test "the #{resource} keyword search exports just the matching records" do
      records = matches.map { |fixture| public_send(resource, fixture).id }

      assert_equal records, export_ids(resource, q: keyword)
    end
  end

  {
    albums: ["tracks_count", :black_album],
    customers: ["invoices_count", :john_doe],
    employees: ["customers_count", :sales_agent],
    genres: ["tracks_count", :metal],
    invoices: ["invoice_lines_count", :invoice_one],
    media_types: ["tracks_count", :mpeg],
    playlists: ["tracks_count", :metal_hits]
  }.each do |resource, (column, first)|
    test "sorting #{resource} by #{column} puts the largest count first" do
      if resource == :customers
        Invoice.create!(invoices(:invoice_one).attributes.except("id"))
      end

      assert_equal public_send(resource, first).id, export_ids(resource, sort: column, direction: "desc").first
    end
  end

  test "employees sort by the associated manager and by subordinate count" do
    manager = employees(:general_manager)
    sales_agent = employees(:sales_agent)

    assert_equal [sales_agent.id, manager.id], export_ids(:employees, sort: "reporting_to", direction: "desc")
    assert_equal [manager.id, sales_agent.id], export_ids(:employees, sort: "subordinates_count", direction: "desc")
  end

  test "invoice lines sort by associated track name" do
    expected = %i[line_one line_two line_three].map { |fixture| invoice_lines(fixture).id }

    assert_equal expected, export_ids(:invoice_lines, sort: "track", direction: "asc")
  end

  test "invoice line totals sort by quantity times price and default an invalid direction to descending" do
    invoice_lines(:line_two).update!(quantity: 3)
    invoice_lines(:line_three).update!(quantity: 2)
    ascending = %i[line_one line_three line_two].map { |fixture| invoice_lines(fixture).id }

    assert_equal ascending, export_ids(:invoice_lines, sort: "total_price", direction: "asc")
    assert_equal ascending.reverse, export_ids(:invoice_lines, sort: "total_price", direction: "sideways")
  end

  test "customers and invoices sort by the associated person's first name" do
    customers(:jane_smith).update!(support_rep: employees(:general_manager))

    assert_equal [customers(:jane_smith).id, customers(:john_doe).id],
      export_ids(:customers, sort: "support_rep", direction: "asc")
    assert_equal [invoices(:invoice_two).id, invoices(:invoice_one).id],
      export_ids(:invoices, sort: "customer", direction: "asc")
  end

  test "the album list can refresh only the matching results" do
    get albums_path, params: { partial_only: true, q: "Black Album", mode: "table" }

    assert_response :success
    assert_select ".workspace-table tbody tr", 1
    assert_select "tr", text: /Black Album/
    assert_select "title", count: 0
  end

  test "a semicolon separated value matches either composer" do
    assert_equal %i[enter_sandman nothing_else_matters master_of_puppets_track stairway_to_heaven].map { |label| tracks(label).id }.sort,
      export_ids(:tracks, composer: "Metallica;Jimmy Page").sort
  end

  private

  def export_ids(resource, **query)
    get public_send("#{resource}_path"), params: query.merge(export: "csv")
    assert_response :success
    CSV.parse(response.body, headers: true).map { |row| row["id"].to_i }
  end
end
