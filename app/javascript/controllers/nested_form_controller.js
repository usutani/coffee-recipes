import { Controller } from "@hotwired/stimulus"

// お湯の投入回数を可変にするためのコントローラー。
// テンプレート内の NEW_RECORD を一意なキーに置き換えて行を追加し、
// 削除時は _destroy を 1 にして行を隠す（既存レコードにも新規行にも対応）。
export default class extends Controller {
  static targets = ["container", "template", "row", "index"]

  connect() {
    this.sequence = 0
    this.renumber()
  }

  add(event) {
    event.preventDefault()

    // 数値のキーにしないと Rails の strong parameters が
    // pours_attributes の項目として許可しない。
    const key = `${Date.now()}${this.sequence++}`
    const html = this.templateTarget.innerHTML.replaceAll("NEW_RECORD", key)
    this.containerTarget.insertAdjacentHTML("beforeend", html)
    this.renumber()
  }

  remove(event) {
    event.preventDefault()

    const row = event.target.closest("[data-nested-form-target='row']")
    if (!row) return

    const destroyField = row.querySelector("input[name$='[_destroy]']")
    if (destroyField) destroyField.value = "1"

    row.classList.add("pour-row--destroyed")
    row.hidden = true
    this.renumber()
  }

  renumber() {
    const visibleRows = this.rowTargets.filter((row) => !row.hidden && !row.classList.contains("pour-row--destroyed"))

    visibleRows.forEach((row, index) => {
      const label = row.querySelector("[data-nested-form-target='index']")
      if (label) label.textContent = `${index + 1}投目`
    })
  }
}
