import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { model: String, loading: String, failure: String }
  static targets = ["status", "fields", "field", "submit", "load"]

  connect() {
    this.refreshLoadButton()
  }

  selectionChanged() {
    this.fieldsTarget.replaceChildren()
    this.submitTarget.disabled = true
    this.statusTarget.textContent = ""
    this.refreshLoadButton()
  }

  refreshLoadButton() {
    this.loadTarget.disabled = !!this.loading || !this.fieldTargets.some(field => field.checked)
  }

  prepareSubmission() {
    for (const group of this.fieldsTarget.querySelectorAll("[data-bulk-field]")) {
      const input = group.querySelector("input[name], select[name], textarea[name]")
      if (!input) continue

      if (group.querySelector("[data-clear-bulk-field]")?.checked) {
        input.value = ""
      } else if (input.value === "") {
        input.disabled = true
      }
    }
  }

  async addFields() {
    const selected = this.fieldTargets.filter(field => field.checked).map(field => field.value)
    this.fieldsTarget.replaceChildren()
    this.submitTarget.disabled = true
    this.statusTarget.textContent = ""
    if (this.loading || !selected.length) return

    const query = new URLSearchParams({ fields: selected.join(","), model: this.modelValue })
    this.loading = true
    this.fieldTargets.forEach(field => { field.disabled = true })
    this.refreshLoadButton()
    this.statusTarget.textContent = this.loadingValue

    try {
      const response = await fetch(`/tools/bulk_edit?${query}`)
      if (!response.ok) throw new Error("Field request failed")

      const document = new DOMParser().parseFromString(await response.text(), "text/html")
      this.fieldsTarget.replaceChildren(...document.querySelectorAll("[data-bulk-field]"))
      this.submitTarget.disabled = this.fieldsTarget.childElementCount === 0
      this.statusTarget.textContent = ""
    } catch {
      this.statusTarget.textContent = this.failureValue
    } finally {
      this.loading = false
      this.fieldTargets.forEach(field => { field.disabled = false })
      this.refreshLoadButton()
    }
  }
}
