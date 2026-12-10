require "application_system_test_case"

class RelatedPaginationSystemTest < ApplicationSystemTestCase
  test "related pagination streams only the collection and preserves the detail DOM" do
    playlist = playlists(:metal_hits)
    genre = genres(:metal)
    media_type = media_types(:mpeg)
    15.times do |index|
      track = tracks(:enter_sandman).dup
      track.update!(name: format("Stream track %02d", index))
      PlaylistTrack.create!(playlist: playlist, track: track)
    end

    login_as users(:admin_user), scope: :user
    [playlist, genre, media_type].each do |parent|
      visit polymorphic_path(parent, locale: "vi", per_page: 10)
      assert_selector ".workspace-related tbody tr", count: 10
      page.execute_script(<<~JS)
        window.originalDetail = document.querySelector("#workspace-record-detail");
        window.originalHeader = document.querySelector(".workspace-header");
        window.originalCollection = document.querySelector(".workspace-related");
        window.streamTargets = [];
        document.addEventListener("turbo:before-stream-render", event => window.streamTargets.push(event.target.getAttribute("target")));
      JS

      within ".workspace-related" do
        find(".pagy-bootstrap .next a[href]").click
        assert_selector ".pagy-bootstrap [aria-current='page']", text: "2"
        assert_selector "tbody tr", count: parent.tracks.count - 10
        find(".pagy-bootstrap .previous a[href]").click
        assert_selector ".pagy-bootstrap [aria-current='page']", text: "1"
        assert_selector "tbody tr", count: 10
      end

      assert page.evaluate_script("window.originalDetail === document.querySelector('#workspace-record-detail') && window.originalHeader === document.querySelector('.workspace-header') && window.originalCollection === document.querySelector('.workspace-related')")
      target = ActionView::RecordIdentifier.dom_id(parent, :related)
      assert_equal [target, target], page.evaluate_script("window.streamTargets")
    end
  end
end
