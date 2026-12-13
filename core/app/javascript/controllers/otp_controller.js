import { Controller } from "@hotwired/stimulus"

// 6-cell OTP field backed by a transparent native <input> overlay.
// Handles typing, paste, autofill, backspace, focus ring sync, and auto-submit at 6 chars.
export default class extends Controller {
  static targets = [ "input", "cell" ]
  static values = { length: { type: Number, default: 6 } }

  connect() {
    this.submitted = false
    this.#render()
  }

  onInput() {
    const raw = this.inputTarget.value || ""
    const cleaned = raw.replace(/[^a-zA-Z0-9]/g, "").toUpperCase().slice(0, this.lengthValue)
    if (this.inputTarget.value !== cleaned) {
      this.inputTarget.value = cleaned
    }
    this.#render()

    if (cleaned.length === this.lengthValue && !this.submitted) {
      this.submitted = true
      this.inputTarget.form?.requestSubmit()
    } else if (cleaned.length < this.lengthValue) {
      this.submitted = false
    }
  }

  onFocus() {
    this.#render(true)
  }

  onBlur() {
    this.#render(false)
  }

  focusInput() {
    this.inputTarget.focus()
  }

  #render(focused = document.activeElement === this.inputTarget) {
    const value = (this.inputTarget.value || "").slice(0, this.lengthValue)
    const activeIndex = Math.min(value.length, this.lengthValue - 1)

    this.cellTargets.forEach((cell, index) => {
      const char = value[index] || ""
      cell.textContent = char
      cell.classList.toggle("is-filled", char.length > 0)
      cell.classList.toggle("is-active", focused && index === activeIndex)
    })
  }
}
