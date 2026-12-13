import { Controller } from "@hotwired/stimulus"
import "chart.js"

export default class extends Controller {
  static targets = ["canvas"]
  static values = { config: Object }

  connect() {
    this.renderChart()
    this.themeObserver = new MutationObserver(() => this.renderChart())
    this.themeObserver.observe(document.documentElement, { attributes: true, attributeFilter: ["data-bs-theme"] })
    this.beforeCache = () => this.destroyChart()
    document.addEventListener("turbo:before-cache", this.beforeCache)
  }

  disconnect() {
    this.themeObserver?.disconnect()
    document.removeEventListener("turbo:before-cache", this.beforeCache)
    this.destroyChart()
  }

  destroyChart() {
    this.chart?.destroy()
    this.chart = null
  }

  renderChart() {
    this.destroyChart()
    if (!globalThis.Chart) return
    const config = this.configValue
    const style = getComputedStyle(document.documentElement)
    const text = style.getPropertyValue("--bs-body-color").trim()
    const grid = style.getPropertyValue("--bs-border-color").trim()
    const accent = style.getPropertyValue("--workspace-chart-bar").trim()
    this.chart = new globalThis.Chart(this.canvasTarget, {
      type: config.type,
      data: {
        labels: config.labels,
        datasets: [{ label: config.label, data: config.values, backgroundColor: accent, borderColor: accent }]
      },
      options: {
        responsive: true, maintainAspectRatio: false, animation: false,
        indexAxis: config.type === "bar" ? "y" : "x",
        plugins: { legend: { display: false } },
        scales: {
          x: { ticks: { color: text }, grid: { color: grid } },
          y: { ticks: { color: text }, grid: { color: grid } }
        }
      }
    })
  }
}
