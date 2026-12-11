import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["search"]

  focusSearch() {
    this.searchTarget.focus()
    this.searchTarget.select()
  }

  focusFilter(event) {
    const key = event.relatedTarget?.dataset.filterKey
    if (!key) return

    const field = Array.from(event.target.querySelectorAll(".filter-holder > [data-field-name]"))
      .find(card => card.dataset.fieldName === key)
    const details = field?.querySelector("details")
    if (!details) return

    this.application.getControllerForElementAndIdentifier(details, "filter-card")?.focus()
  }
}
