require "test_helper"

class WorkspaceFormContractsTest < ActionDispatch::IntegrationTest
  setup { sign_in_admin }

  {
    artist: [:artists, :metallica, :name],
    customer: [:customers, :john_doe, :first_name],
    employee: [:employees, :sales_agent, :first_name],
    genre: [:genres, :rock, :name],
    invoice: [:invoices, :invoice_one, :billing_address],
    invoice_line: [:invoice_lines, :line_one, :quantity],
    media_type: [:media_types, :mpeg, :name],
    playlist: [:playlists, :rock_classics, :name],
    playlist_track: [:playlist_tracks, :pt_enter_sandman, :playlist_id],
    track: [:tracks, :enter_sandman, :name]
  }.each do |resource, (fixtures, label, attribute)|
    test "invalid #{resource} updates preserve the record and report errors to HTML and JSON clients" do
      record = public_send(fixtures, label)
      original_value = record.public_send(attribute)

      [nil, :json].each do |format|
        path = public_send("#{resource}_path", record, format: format)
        patch path, params: { resource => { attribute => "" } }
        assert_response :unprocessable_entity
        assert_equal original_value, record.reload.public_send(attribute)

        if format == :json
          assert response.parsed_body.key?(attribute.to_s), response.body
        else
          assert_select "form[action='#{public_send("#{resource}_path", record)}']"
        end
      end
    end
  end

  {
    customer: [:customers, :first_name],
    employee: [:employees, :first_name],
    invoice_line: [:invoice_lines, :quantity],
    media_type: [:media_types, :name],
    playlist: [:playlists, :name]
  }.each do |resource, (collection, attribute)|
    test "invalid #{resource} creates return a form or field errors without saving" do
      model = resource.to_s.classify.constantize

      [nil, :json].each do |format|
        path = public_send("#{collection}_path", format: format)
        assert_no_difference(-> { model.count }) do
          post path, params: { resource => { attribute => "" } }
        end

        assert_response :unprocessable_entity

        if format == :json
          assert response.parsed_body.key?(attribute.to_s), response.body
        else
          assert_select "form[action='#{public_send("#{collection}_path")}']"
        end
      end
    end
  end

  %i[employee genre invoice_line media_type playlist playlist_track].each do |resource|
    test "the #{resource} create page presents a form for the collection" do
      get public_send("new_#{resource}_path")

      assert_response :success
      assert_select "form[action='#{public_send("#{resource.to_s.pluralize}_path")}'][method='post']"
    end
  end

  test "an administrator can move a membership over HTML and JSON" do
    membership = playlist_tracks(:pt_enter_sandman)
    empty_playlist = playlists(:empty_playlist)
    rock_classics = playlists(:rock_classics)

    patch playlist_track_path(membership), params: { playlist_track: { playlist_id: empty_playlist.id } }
    assert_redirected_to playlist_track_path(membership)
    assert_equal empty_playlist.id, membership.reload.playlist_id

    patch playlist_track_path(membership, format: :json),
      params: { playlist_track: { playlist_id: rock_classics.id } }

    assert_response :ok
    assert_equal rock_classics.id, response.parsed_body.fetch("playlist_id")
    assert_equal rock_classics.id, membership.reload.playlist_id
  end
end
