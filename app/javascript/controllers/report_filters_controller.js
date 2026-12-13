import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["range", "date"]

  rangeChanged() {
    if (this.rangeTarget.value !== "custom") {
      this.dateTargets.forEach(field => { field.value = "" })
    }
  }

  dateChanged() {
    this.rangeTarget.value = "custom"
  }
}
