import { Controller } from "@hotwired/stimulus"

// ④ 収入の内訳：
// - 対象年を選んだら、すぐにその年を表示する（JavaScript が動かないときは「表示」ボタンで送る）
// - 「表をコピー」で、表をタブ区切りの文字にしてクリップボードに入れる（Excel などに貼り付けられる）
export default class extends Controller {
  static targets = ["form", "table", "status"]

  changeYear() {
    this.formTarget.requestSubmit()
  }

  async copy() {
    const text = Array.from(this.tableTarget.querySelectorAll("tr"))
      .map((row) => Array.from(row.querySelectorAll("th, td"))
        .map((cell) => cell.innerText.replace(/\s+/g, " ").trim())
        .join("\t"))
      .join("\n")

    try {
      await navigator.clipboard.writeText(text)
      this.showStatus("表をコピーしました")
    } catch {
      this.showStatus("コピーできませんでした。表を選んでコピーしてください")
    }
  }

  showStatus(message) {
    if (!this.hasStatusTarget) return

    this.statusTarget.textContent = message
  }
}
