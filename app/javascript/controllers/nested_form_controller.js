import { Controller } from "@hotwired/stimulus"

// お湯の投入回数を可変にするためのコントローラー。
// テンプレート内の NEW_RECORD を一意なキーに置き換えて行を追加し、
// 削除時は _destroy を 1 にして行を隠す（既存レコードにも新規行にも対応）。
export default class extends Controller {
  static targets = ["container", "template", "row", "index", "lastPourTotal"]

  connect() {
    this.sequence = 0
    this.renumber()
    this.updateLastPourTotal()
  }

  add(event) {
    event.preventDefault()

    // 数値のキーにしないと Rails の strong parameters が
    // pours_attributes の項目として許可しない。
    const key = `${Date.now()}${this.sequence++}`
    const html = this.templateTarget.innerHTML.replaceAll("NEW_RECORD", key)
    this.containerTarget.insertAdjacentHTML("beforeend", html)
    this.renumber()
    this.updateLastPourTotal()
  }

  remove(event) {
    event.preventDefault()

    const row = event.target.closest("[data-nested-form-target='row']")
    if (!row) return

    const destroyField = row.querySelector("input[name$='[_destroy]']")
    if (destroyField) destroyField.value = "1"

    // 隠した欄に不正な値が残っていると、ブラウザの検証が理由を示さずに送信を止める。
    row.querySelectorAll("input:not([type='hidden'])").forEach((input) => { input.disabled = true })

    row.classList.add("pour-row--destroyed")
    row.hidden = true
    this.renumber()
    this.updateLastPourTotal()
  }

  updateLastPourTotal() {
    if (!this.hasLastPourTotalTarget) return

    let finalPour = null

    this.visibleRows().forEach((row) => {
      const minutes = this.readNumber(row.querySelector("input[name$='[minutes]']"))
      const seconds = this.readNumber(row.querySelector("input[name$='[seconds]']"))
      const water = this.readNumber(row.querySelector("input[name$='[water_grams]']"))
      const time = (minutes ?? 0) * 60 + (seconds ?? 0)

      // Recipe#final_pour と同じ規則で選び、画面の総量と保存される総量をそろえる。
      if (!finalPour || time > finalPour.time || (time === finalPour.time && water >= finalPour.water)) {
        finalPour = { time, water }
      }
    })

    this.lastPourTotalTarget.textContent = finalPour && finalPour.water !== null
      ? `${this.formatGrams(finalPour.water)}g`
      : "—"
  }

  renumber() {
    this.visibleRows().forEach((row, index) => {
      const label = row.querySelector("[data-nested-form-target='index']")
      if (label) label.textContent = `${index + 1}投目`
    })
  }

  visibleRows() {
    return this.rowTargets.filter((row) => !row.hidden && !row.classList.contains("pour-row--destroyed"))
  }

  readNumber(input) {
    if (!input) return null

    const raw = input.value.trim()
    if (raw === "") return null

    const value = Number(raw)
    return Number.isNaN(value) ? null : value
  }

  formatGrams(value) {
    return new Intl.NumberFormat("ja-JP", { maximumFractionDigits: 1 }).format(value)
  }
}
