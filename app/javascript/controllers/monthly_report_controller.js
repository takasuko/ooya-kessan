import { Controller } from "@hotwired/stimulus"

// ⑤ 月次入力：入力に合わせて「入力した合計」と、報告書の収入合計との照合を書き換える。
// 計算は表示のためだけで、保存する値には関係しない（保存はサーバーで行う）
export default class extends Controller {
  static targets = ["amount", "columnTotal", "grandTotal", "reportTotal", "matchStatus"]

  connect() {
    this.recalculate()
  }

  recalculate() {
    const totals = {}
    this.amountTargets.forEach((input) => {
      const column = input.dataset.column
      totals[column] = (totals[column] || 0) + this.toAmount(input.value)
    })

    let grandTotal = 0
    this.columnTotalTargets.forEach((cell) => {
      const total = totals[cell.dataset.column] || 0
      cell.textContent = this.format(total)
      grandTotal += total
    })
    if (this.hasGrandTotalTarget) this.grandTotalTarget.textContent = this.format(grandTotal)

    this.updateMatchStatus(grandTotal)
  }

  // 照合用の欄が空なら何も出さない。入っていれば「一致しています」か差額を出す
  updateMatchStatus(grandTotal) {
    if (!this.hasMatchStatusTarget || !this.hasReportTotalTarget) return

    const status = this.matchStatusTarget
    const reportValue = this.reportTotalTarget.value.trim()
    status.classList.remove("hidden", "bg-green-100", "text-green-800", "bg-red-100", "text-red-700")

    if (reportValue === "") {
      status.textContent = ""
      status.classList.add("hidden")
      return
    }

    const difference = grandTotal - this.toAmount(reportValue)
    if (difference === 0) {
      status.textContent = "一致しています"
      status.classList.add("bg-green-100", "text-green-800")
    } else {
      const sign = difference > 0 ? "+" : "−"
      status.textContent = `一致していません（差額 ${sign}${this.format(Math.abs(difference))} 円）`
      status.classList.add("bg-red-100", "text-red-700")
    }
  }

  // 0 以上の整数だけを数える（空欄や不正な値は 0）
  toAmount(value) {
    return /^\d+$/.test(String(value).trim()) ? Number(value) : 0
  }

  format(number) {
    return number.toLocaleString("ja-JP")
  }
}
