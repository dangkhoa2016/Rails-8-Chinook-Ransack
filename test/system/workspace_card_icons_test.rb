require "application_system_test_case"

class WorkspaceCardIconsSystemTest < ApplicationSystemTestCase
  test "metadata SVGs render and fit in mobile cards" do
    login_as users(:regular_user), scope: :user
    visit albums_path(mode: "card", q: "Black Album", locale: "en")
    assert_selector ".workspace-card-field-icon use", count: 2
    assert_selector ".workspace-card-field[title]", count: 2
    assert_selector ".workspace-album-count .workspace-card-field-value", text: "2"
    assert_selector ".workspace-album-artist .workspace-card-field-value a", text: "Metallica"
    assert page.evaluate_script(<<~JS)
      (() => {
        const artist = document.querySelector(".workspace-album-artist").getBoundingClientRect()
        const count = document.querySelector(".workspace-album-count").getBoundingClientRect()
        return count.top >= artist.bottom && Math.abs(count.left - artist.left) < 1
      })()
    JS
    assert page.evaluate_script(<<~JS)
      Array.from(document.querySelectorAll(".workspace-card-field-icon use")).every(node => {
        const bounds = node.getBBox()
        return bounds.width > 0 && bounds.height > 0
      })
    JS
    window = current_window
    original_size = window.size
    window.resize_to(375, 812)
    assert page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
    visit customers_path(mode: "card", locale: "vi")
    assert_selector ".workspace-card-field[data-column='city'] svg use"
    assert_equal "column", page.evaluate_script("getComputedStyle(document.querySelector('.workspace-card-metadata')).flexDirection")
    assert page.evaluate_script(<<~JS)
      Array.from(document.querySelectorAll(".workspace-card-field-icon use")).every(node => {
        const bounds = node.getBBox()
        return bounds.width > 0 && bounds.height > 0
      })
    JS
    assert page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
  ensure
    window&.resize_to(*original_size) if original_size
  end
  test "store card metadata stacks on separate lines without changing music cards" do
    login_as users(:regular_user), scope: :user

    [customers_path, employees_path, invoices_path, invoice_lines_path].each do |path|
      visit "#{path}?mode=card"
      assert_selector ".workspace-record .workspace-card-metadata"
      assert page.evaluate_script(<<~JS), path
        Array.from(document.querySelectorAll(".workspace-card-metadata")).every(metadata => {
          const fields = Array.from(metadata.querySelectorAll(".workspace-card-field"), field => field.getBoundingClientRect())
          return fields.length > 1 &&
            getComputedStyle(metadata).flexDirection === "column" &&
            fields.every((field, index) => index === 0 ||
              (field.top >= fields[index - 1].bottom - 1 && Math.abs(field.left - fields[0].left) < 1))
        })
      JS
    end

    visit tracks_path(mode: "card")
    assert_selector ".workspace-record .workspace-card-metadata"
    assert_equal "row", page.evaluate_script("getComputedStyle(document.querySelector('.workspace-card-metadata')).flexDirection")
  end

end
