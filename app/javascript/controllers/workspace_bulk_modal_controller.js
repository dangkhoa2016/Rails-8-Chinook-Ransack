import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["frame"]

  show() {
    const panel = document.getElementById("workspace-bulk-actions")
    if (panel?.classList.contains("show") || panel?.classList.contains("hiding")) {
      panel.addEventListener("hidden.bs.offcanvas", () => this.open(), { once: true })
      bootstrap.Offcanvas.getInstance(panel)?.hide()
    } else {
      this.open()
    }
  }

  open() {
    if (this.element.isConnected) bootstrap.Modal.getOrCreateInstance(this.element).show()
  }

  dismiss() {
    const modal = bootstrap.Modal.getInstance(this.element)
    if (!modal) return

    // Bootstrap ignores hide() during its opening transition.
    if (!this.shown) {
      this.element.addEventListener("shown.bs.modal", () => modal.hide(), { once: true })
    } else {
      modal.hide()
    }
  }

  markShown() {
    this.shown = true
  }

  reset() {
    this.shown = false
    const changed = this.frameTarget.querySelector("[data-bulk-result-success]")
    this.frameTarget.removeAttribute("src")
    this.frameTarget.replaceChildren()
    if (changed && !this.caching) Turbo.visit(window.location.href, { action: "replace" })
  }

  close() {
    this.caching = true
    bootstrap.Modal.getInstance(this.element)?.hide()
    this.element.dispatchEvent(new Event("transitionend"))
  }
}
