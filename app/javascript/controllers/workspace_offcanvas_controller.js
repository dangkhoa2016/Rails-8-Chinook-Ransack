import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  close() {
    const panel = this.element
    if (panel.classList.contains("showing")) panel.dispatchEvent(new Event("transitionend"))
    if (!panel.classList.contains("show") && !panel.classList.contains("hiding")) return

    // Complete Bootstrap's own cleanup before Turbo snapshots or replaces the DOM.
    bootstrap.Offcanvas.getInstance(panel)?.hide()
    panel.dispatchEvent(new Event("transitionend"))
    panel.parentElement.querySelectorAll(".offcanvas-backdrop").forEach(backdrop => {
      backdrop.dispatchEvent(new Event("transitionend"))
    })
  }
}
