import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["all", "record", "toolbar", "count", "ids", "notice", "submit"]
  static values = { limit: Number }

  connect() {
    this.offPageIds = []
    this.refresh()
  }

  toggleAll() {
    this.recordTargets.forEach(record => { record.checked = this.allTarget.checked })
    this.refresh()
  }

  selectMatches(event) {
    const matches = event.params.ids.map(String)
    const visibleIds = new Set(this.recordTargets.map(record => record.value))
    this.offPageIds = matches.filter(id => !visibleIds.has(id))
    this.recordTargets.forEach(record => { record.checked = matches.includes(record.value) })
    this.refresh()
  }

  clear() {
    this.offPageIds = []
    this.recordTargets.forEach(record => { record.checked = false })
    this.refresh()
    if (this.hasAllTarget) this.allTarget.focus()
  }

  refresh() {
    if (!this.hasToolbarTarget) return

    const checked = this.recordTargets.filter(record => record.checked)
    const ids = [...this.offPageIds, ...checked.map(record => record.value)]
    this.countTarget.textContent = ids.length
    this.toolbarTarget.hidden = ids.length === 0
    const exceedsLimit = ids.length > this.limitValue
    this.noticeTarget.hidden = !exceedsLimit
    this.submitTargets.forEach(button => { button.disabled = exceedsLimit })
    this.idsTargets.forEach(input => { input.value = ids.join(",") })

    if (this.hasAllTarget) {
      this.allTarget.checked = checked.length > 0 && checked.length === this.recordTargets.length
      this.allTarget.indeterminate = checked.length > 0 && checked.length < this.recordTargets.length
    }
  }
}
