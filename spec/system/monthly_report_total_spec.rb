require "rails_helper"

# シナリオ 4：月次入力の「入力した合計」が、入力に合わせて変わる（Stimulus が動いていること）
RSpec.describe "月次入力の合計", type: :system do
  let(:user) { create(:user) }
  let(:property) { create(:property, user: user) }
  let(:room) { create(:room, property: property, number: "101") }

  before do
    create(:contract, room: room, tenant_name: "例題 次郎",
                      starts_on: Date.new(2025, 4, 1), ends_on: Date.new(2027, 3, 31),
                      moved_in_on: Date.new(2025, 4, 1), moved_out_on: nil,
                      monthly_rent: 55_000, common_fee: 3_000)
    sign_in_via_form(user)
  end

  def grand_total
    find("[data-monthly-report-target='grandTotal']")
  end

  def column_total(column)
    find("[data-monthly-report-target='columnTotal'][data-column='#{column}']")
  end

  it "金額を入力すると、保存しなくても合計と照合の表示が変わる" do
    visit monthly_report_path(month: "2025-04")
    # 未登録の月は、契約の月額（55,000 + 3,000）が初期値
    expect(grand_total).to have_text "58,000"

    fill_in "101 駐車料", with: "2000"
    expect(column_total("parking_fee")).to have_text "2,000"
    expect(grand_total).to have_text "60,000"

    fill_in "101 敷金（受領）", with: "110000"
    expect(grand_total).to have_text "170,000"

    # 報告書の収入合計との照合
    fill_in "報告書の収入合計（照合用）", with: "170000"
    expect(page).to have_content "一致しています"
    fill_in "報告書の収入合計（照合用）", with: "169000"
    expect(page).to have_content "一致していません（差額 +1,000 円）"
  end
end
