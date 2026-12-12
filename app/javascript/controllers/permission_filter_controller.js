import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["query", "row", "count", "empty"]

  connect() {
    this.refresh()
  }

  refresh() {
    const terms = this.queryTarget.value.toLowerCase().trim().split(/\s+/).filter(Boolean)
    let count = 0
    this.rowTargets.forEach(row => {
      const text = row.dataset.search.toLowerCase()
      row.hidden = !terms.every(term => text.includes(term))
      if (!row.hidden) count += 1
    })
    this.countTarget.textContent = count
    this.emptyTarget.hidden = count !== 0
  }

  clear() {
    this.queryTarget.value = ""
    this.refresh()
    this.queryTarget.focus()
  }
}
