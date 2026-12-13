import { Controller } from "@hotwired/stimulus"
import "chart.js"

export default class extends Controller {
  static targets = ["canvas"]
  static values = { config: Object }

  connect() {
    this.renderChart()
    this.tabShown = () => {
      if (!this.element.getClientRects().length) return
      if (this.chart) this.chart.resize()
      else this.renderChart()
    }
    document.addEventListener("shown.bs.tab", this.tabShown)
    this.themeObserver = new MutationObserver(() => this.renderChart())
    this.themeObserver.observe(document.documentElement, { attributes: true, attributeFilter: ["data-bs-theme"] })
    this.beforeCache = () => this.destroyChart()
    document.addEventListener("turbo:before-cache", this.beforeCache)
  }

  disconnect() {
    document.removeEventListener("shown.bs.tab", this.tabShown)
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
    if (!globalThis.Chart || !this.element.getClientRects().length) return
    const config = this.configValue
    const style = getComputedStyle(document.documentElement)
    const text = style.getPropertyValue("--bs-body-color").trim()
    const grid = style.getPropertyValue("--bs-border-color").trim()
    const accent = style.getPropertyValue("--workspace-chart-bar").trim()
    const circular = config.type === "doughnut"
    const palette = [accent, "#348b83", "#d0873e", "#be648d", "#7792bd", "#8c9e46", "#9d75ba", "#a56c59", "#679aab", "#a19570"]
    this.chart = new globalThis.Chart(this.canvasTarget, {
      type: config.type,
      data: {
        labels: config.labels,
        datasets: [{ label: config.label, data: config.values, backgroundColor: circular ? palette : accent, borderColor: circular ? grid : accent }]
      },
      options: {
        responsive: true, maintainAspectRatio: false, animation: false,
        indexAxis: config.type === "bar" ? "y" : "x",
        plugins: { legend: { display: circular, labels: { color: text }, position: "bottom" } },
        scales: circular ? {} : {
          x: { ticks: { color: text }, grid: { color: grid } },
          y: { ticks: { color: text }, grid: { color: grid } }
        }
      }
    })
  }
}
