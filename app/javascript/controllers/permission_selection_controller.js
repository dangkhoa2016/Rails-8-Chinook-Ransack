import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["master", "group", "permission"]

  connect() {
    this.refresh()
  }

  toggleAll(event) {
    this.permissionTargets.forEach(input => { input.checked = event.target.checked })
    this.refresh()
  }

  toggleGroup(event) {
    const group = event.target.closest("[data-permission-selection-target='group']")
    this.permissionsIn(group).forEach(input => { input.checked = event.target.checked })
    this.refresh()
  }

  refresh() {
    if (this.hasMasterTarget) this.sync(this.masterTarget, this.permissionTargets)
    this.groupTargets.forEach(group => {
      const toggle = group.querySelector("[data-permission-group-toggle]")
      if (toggle) this.sync(toggle, this.permissionsIn(group))
    })
  }

  permissionsIn(group) {
    return this.permissionTargets.filter(input => group.contains(input))
  }

  sync(toggle, permissions) {
    const count = permissions.filter(input => input.checked).length
    toggle.checked = permissions.length > 0 && count === permissions.length
    toggle.indeterminate = count > 0 && count < permissions.length
  }
}
