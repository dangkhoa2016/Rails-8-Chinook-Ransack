import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["summary"]
  static values = { selectedLabel: String }

  connect() {
    this.refresh()
  }

  disconnect() {
    clearTimeout(this.highlightTimer)
    this.element.closest(".workspace-filter-card")?.classList.remove("animated-border")
  }

  focus() {
    this.element.open = true
    const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches
    this.element.scrollIntoView({ block: "center", behavior: reduceMotion ? "instant" : "smooth" })
    this.element.querySelector("summary").focus({ preventScroll: true })
    this.highlight()
  }

  highlight() {
    const card = this.element.closest(".workspace-filter-card")
    if (!card) return

    clearTimeout(this.highlightTimer)
    card.classList.add("animated-border")
    this.highlightTimer = setTimeout(() => card.classList.remove("animated-border"), 3000)
  }

  refresh() {
    const values = Array.from(this.element.querySelectorAll("input[name], select[name]"))
      .flatMap(field => {
        if (field.tagName === "SELECT") {
          const selected = Array.from(field.selectedOptions).filter(option => option.value && !option.disabled)
          if (field.multiple && selected.length > 1) return [`${this.selectedLabelValue}: ${selected.length}`]
          return selected.map(option => option.text)
        }
        return field.value ? [field.value] : []
      })
    this.summaryTarget.textContent = values.join(" – ")
  }
}
