import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// 円形タイマー。最終投入時刻を一周分として経過を表示し、
// 1つのボタンで開始とリセットを切り替える。
export default class extends Controller {
  static targets = ["display", "progress", "statusText", "statusNote", "button", "pour", "tick"]
  static values = { duration: Number, countdown: { type: Number, default: 3 }, brewUrl: String }

  connect() {
    this.running = false
    this.completed = false
    this.counting = false
    this.brewMarked = false
    this.frame = null
    this.elapsed = 0
    this.startedAt = null
    this.gaugeLength = parseFloat(this.progressTarget.getAttribute("stroke-dasharray"))

    this.reset()
  }

  disconnect() {
    this.cancelFrame()
  }

  toggle(event) {
    event.preventDefault()

    if (this.running || this.completed) {
      this.reset()
    } else {
      this.start()
    }
  }

  start() {
    if (this.running || this.durationValue <= 0) return

    // 最初の投入が0秒だと、押した瞬間に注ぎ始めることになる。
    // ケトルを持つ余裕を作るため、その場合だけカウントダウンを挿む。
    const preRollSeconds = this.needsCountdown() ? this.countdownValue : 0

    // カウントダウン終了と0:00が同じ時刻になるようにする。
    this.startedAt = Date.now() + preRollSeconds * 1000
    this.counting = preRollSeconds > 0
    this.brewMarked = false
    this.running = true
    this.completed = false
    this.element.classList.remove("brew--complete")
    this.statusNoteTarget.hidden = true
    this.showResetButton()

    this.update()

    if (this.running) {
      this.frame = requestAnimationFrame(() => this.animate())
    }
  }

  animate() {
    if (!this.running) return

    this.update()

    if (this.running) {
      this.frame = requestAnimationFrame(() => this.animate())
    }
  }

  finish() {
    this.running = false
    this.completed = true
    this.cancelFrame()
    this.elapsed = this.durationValue
    this.element.classList.add("brew--complete")
    this.renderProgress(this.durationValue)
    this.renderSchedule(this.durationValue)
    this.statusTextTarget.textContent = this.completionStatus()
    this.statusNoteTarget.hidden = false
    this.showResetButton()
  }

  reset() {
    this.running = false
    this.completed = false
    this.counting = false
    this.brewMarked = false
    this.cancelFrame()
    this.elapsed = 0

    this.element.classList.remove("brew--complete", "brew--countdown")
    this.buttonTarget.disabled = this.durationValue <= 0
    this.buttonTarget.textContent = "開始"
    this.buttonTarget.classList.add("button--primary")
    this.buttonTarget.classList.remove("button--secondary")

    this.renderProgress(0)
    this.clearSchedule()
    this.statusNoteTarget.hidden = true
    this.statusTextTarget.textContent = this.durationValue > 0
      ? "開始を押すとスタートします"
      : "すべての投入が0秒です"
  }

  update() {
    const now = Date.now()

    if (now < this.startedAt) {
      this.renderCountdown(this.startedAt - now)
      return
    }

    this.stopCountdown()
    this.markBrewed()

    const elapsed = Math.min((now - this.startedAt) / 1000, this.durationValue)
    this.elapsed = elapsed

    this.renderProgress(elapsed)
    const currentIndex = this.renderSchedule(elapsed)

    if (elapsed >= this.durationValue) {
      this.finish()
    } else {
      this.renderStatus(currentIndex)
    }
  }

  needsCountdown() {
    const first = this.pourTargets[0]

    return Boolean(first) && Number(first.dataset.timeSeconds) === 0
  }

  renderCountdown(remainingMilliseconds) {
    this.element.classList.add("brew--countdown")
    this.displayTarget.textContent = String(Math.ceil(remainingMilliseconds / 1000))
    this.statusTextTarget.textContent = "まもなく開始"
  }

  stopCountdown() {
    if (!this.counting) return

    this.counting = false
    this.element.classList.remove("brew--countdown")
  }

  // カウントダウンを抜けて実際に淹れ始めた時点で、最終使用日時を記録する。
  // 「戻る」で開く一覧に古い使用日時が残らないよう、記録できたら Turbo のキャッシュを消す。
  // 記録に失敗してもタイマーの動作は妨げない。
  markBrewed() {
    if (this.brewMarked || !this.brewUrlValue) return

    this.brewMarked = true

    fetch(this.brewUrlValue, {
      method: "POST",
      credentials: "same-origin",
      headers: {
        "X-CSRF-Token": this.csrfToken(),
        "Accept": "text/plain"
      }
    }).then((response) => {
      if (response.ok) Turbo.cache.clear()
    }).catch(() => {})
  }

  csrfToken() {
    return document.querySelector("meta[name='csrf-token']")?.content || ""
  }

  renderProgress(elapsed) {
    this.displayTarget.textContent = this.formatClock(Math.floor(elapsed))

    const ratio = this.durationValue > 0
      ? Math.min(elapsed / this.durationValue, 1)
      : 0

    this.progressTarget.style.strokeDashoffset = `${this.gaugeLength * (1 - ratio)}`
  }

  renderSchedule(elapsed) {
    let currentIndex = -1

    this.pourTargets.forEach((row, index) => {
      if (elapsed >= Number(row.dataset.timeSeconds)) currentIndex = index
    })

    this.pourTargets.forEach((row, index) => {
      const reached = elapsed >= Number(row.dataset.timeSeconds)

      row.classList.toggle("is-complete", index < currentIndex)
      row.classList.toggle("is-current", index === currentIndex)

      const tick = this.tickTargets[index]
      if (tick) tick.classList.toggle("timer__tick--reached", reached)
    })

    return currentIndex
  }

  renderStatus(currentIndex) {
    if (currentIndex >= 0) {
      const row = this.pourTargets[currentIndex]
      this.statusTextTarget.textContent = `${currentIndex + 1}投目 ${this.formatGrams(row.dataset.waterGrams)} を投入`
    } else if (this.pourTargets.length > 0) {
      const first = this.pourTargets[0]
      this.statusTextTarget.textContent = `最初の投入 ${this.formatClock(Number(first.dataset.timeSeconds))} ・ ${this.formatGrams(first.dataset.waterGrams)}`
    }
  }

  completionStatus() {
    const lastIndex = this.pourTargets.length - 1
    const finalPour = this.pourTargets[lastIndex]

    if (!finalPour) return "投入完了"

    return `${lastIndex + 1}投目 ${this.formatGrams(finalPour.dataset.waterGrams)} で投入完了`
  }

  clearSchedule() {
    this.pourTargets.forEach((row) => {
      row.classList.remove("is-complete", "is-current")
    })

    this.tickTargets.forEach((tick) => {
      tick.classList.remove("timer__tick--reached")
    })
  }

  showResetButton() {
    this.buttonTarget.textContent = "リセット"
    this.buttonTarget.classList.remove("button--primary")
    this.buttonTarget.classList.add("button--secondary")
  }

  cancelFrame() {
    if (this.frame) cancelAnimationFrame(this.frame)
    this.frame = null
  }

  formatClock(totalSeconds) {
    const seconds = Math.max(0, Math.floor(totalSeconds))
    const minutes = Math.floor(seconds / 60)
    const remainder = seconds % 60

    return `${minutes}:${String(remainder).padStart(2, "0")}`
  }

  formatGrams(value) {
    const grams = new Intl.NumberFormat("ja-JP", { maximumFractionDigits: 1 }).format(Number(value))

    return `${grams}g`
  }
}
