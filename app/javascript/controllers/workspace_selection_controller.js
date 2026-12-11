import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["scope", "custom", "record", "toolbar", "idleTrigger", "count", "ids", "notice", "submit", "empty"]
  static values = { limit: Number }

  connect() {
    this.offPageIds = []
    this.refresh()
  }

  selectScope(event) {
    const scope = event.currentTarget.value
    this.offPageIds = []
    if (scope === "matches") {
      const matches = event.params.ids.map(String)
      const visibleIds = new Set(this.recordTargets.map(record => record.value))
      this.offPageIds = matches.filter(id => !visibleIds.has(id))
      this.recordTargets.forEach(record => { record.checked = matches.includes(record.value) })
    } else {
      this.recordTargets.forEach(record => { record.checked = scope === "page" })
    }
    this.refresh()
  }

  clear() {
    this.offPageIds = []
    this.recordTargets.forEach(record => { record.checked = false })
    this.refresh()
    const none = this.scopeTargets.find(scope => scope.value === "none")
    if (none?.closest(".offcanvas.show")) none.focus()
  }

  refresh() {
    if (!this.hasToolbarTarget) return

    const checked = this.recordTargets.filter(record => record.checked)
    const ids = [...this.offPageIds, ...checked.map(record => record.value)]
    this.countTargets.forEach(count => { count.textContent = ids.length })
    this.toolbarTarget.hidden = ids.length === 0
    this.idleTriggerTarget.hidden = ids.length > 0
    const exceedsLimit = ids.length > this.limitValue
    this.noticeTargets.forEach(notice => { notice.hidden = !exceedsLimit })
    this.emptyTargets.forEach(empty => { empty.hidden = ids.length !== 0 })
    this.submitTargets.forEach(button => { button.disabled = exceedsLimit || ids.length === 0 })
    this.idsTargets.forEach(input => { input.value = ids.join(",") })

    const matches = this.scopeTargets.find(scope => scope.value === "matches")
    const matchingIds = matches ? JSON.parse(matches.dataset.workspaceSelectionIdsParam).map(String) : []
    const selectedIds = new Set(ids)
    let scope = "custom"
    if (ids.length === 0) scope = "none"
    else if (matches && matchingIds.length === selectedIds.size && matchingIds.every(id => selectedIds.has(id))) scope = "matches"
    else if (this.offPageIds.length === 0 && checked.length === this.recordTargets.length) scope = "page"

    this.scopeTargets.forEach(option => { option.checked = option.value === scope })
    this.customTargets.forEach(status => { status.hidden = scope !== "custom" })
  }
}
