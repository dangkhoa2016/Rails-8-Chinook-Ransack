import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["button"]

  connect() {
    let theme = "light"
    try {
      if (localStorage.getItem("chinook-theme") === "dark") theme = "dark"
    } catch (_) {
      // Storage can be disabled by browser privacy settings.
    }
    this.apply(theme)
  }

  toggle() {
    const theme = document.documentElement.dataset.bsTheme === "dark" ? "light" : "dark"
    this.apply(theme)
    try {
      localStorage.setItem("chinook-theme", theme)
    } catch (_) {
      // The current page can still change theme without storage.
    }
  }

  apply(theme) {
    document.documentElement.dataset.bsTheme = theme
    this.buttonTarget.setAttribute("aria-pressed", String(theme === "dark"))
    this.buttonTarget.querySelector("i").className = theme === "dark" ? "bi bi-sun" : "bi bi-moon-stars"
  }
}
