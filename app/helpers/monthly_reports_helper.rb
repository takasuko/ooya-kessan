module MonthlyReportsHelper
  # 列の見出し（画面の列の順）。敷金は deposit_movements に「受領」として保存する
  MONTHLY_REPORT_COLUMNS = {
    rent: "賃料",
    common_fee: "共益費",
    parking_fee: "駐車料",
    key_money: "礼金・更新料",
    other_income: "その他",
    deposit: "敷金（受領）"
  }.freeze

  # 2026/11/1 → 「2026年11月」
  def japanese_month(date)
    "#{date.year}年#{date.month}月"
  end

  # 上に並べる 1〜12 月のチップ。今開いている月は濃く、登録済みの月には ✓ を付ける
  def month_chip(month, current:, registered:)
    color = current ? "border-brand bg-brand-light font-bold text-brand" : "border-gray-300 bg-white text-gray-700 hover:bg-gray-50"
    classes = "rounded border px-2.5 py-1 text-xs #{color}"
    label = "#{month.month}月"
    label += " ✓" if registered

    link_to label, monthly_report_path(month: MonthlyReport.format_month(month)),
            class: classes, aria: { current: (current ? "page" : nil) },
            title: (registered ? "登録済み" : "未登録")
  end

  # 金額の入力欄。エラーがある欄は赤い枠にする
  def monthly_amount_field(row, attribute)
    invalid = row.errors.include?(attribute)
    border = invalid ? "border-red-500 bg-red-50" : "border-gray-300"

    number_field_tag "monthly_report[rows][#{row.contract.id}][#{attribute}]", row.field_value(attribute),
                     id: "monthly_report_#{row.contract.id}_#{attribute}",
                     min: 0, step: 1, max: Contract::MAX_AMOUNT - 1, inputmode: "numeric",
                     aria: { label: "#{row.contract.room.number} #{MONTHLY_REPORT_COLUMNS[attribute]}",
                             invalid: invalid },
                     data: { monthly_report_target: "amount", column: attribute },
                     class: "w-24 rounded border #{border} px-2 py-1.5 text-right text-sm focus:border-brand focus:outline-none"
  end
end
