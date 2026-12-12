require "rails_helper"

# シナリオ 3：敷金を月次入力で受け取り、入居者の詳細で返還・償却を記録する
RSpec.describe "敷金の受領・返還・償却", type: :system do
  let(:user) { create(:user) }
  let(:property) { create(:property, user: user) }
  let(:room) { create(:room, property: property, number: "101") }
  let!(:contract) do
    create(:contract, room: room, tenant_name: "試験 花子",
                      starts_on: Date.new(2025, 4, 1), ends_on: Date.new(2027, 3, 31),
                      moved_in_on: Date.new(2025, 4, 1), moved_out_on: nil,
                      monthly_rent: 55_000, common_fee: 3_000)
  end

  before { sign_in_via_form(user) }

  # 敷金の動きのフォームに入力して追加する
  def add_deposit_movement(kind:, amount:, on:)
    within "#deposit_movements" do
      fill_in "日付", with: on
      select kind, from: "種類"
      fill_in "金額", with: amount
      click_button "敷金の動きを追加"
    end
  end

  it "期末残高と名義書換料その他に反映される" do
    # 月次入力の敷金欄で 120,000 を受け取る
    visit monthly_report_path(month: "2025-04")
    fill_in "101 敷金（受領）", with: "120000"
    click_button "この内容で登録"
    expect(page).to have_content "2025年4月分を保存しました。"

    # 入居者の詳細で、返還 50,000・償却 30,000 を記録する
    visit contract_path(contract)
    expect(page).to have_content "2025年4月分の月次入力" # 月次入力から作った受領
    add_deposit_movement(kind: "返還", amount: "50000", on: Date.new(2025, 10, 31))
    expect(page).to have_content "敷金の返還を記録しました。"
    add_deposit_movement(kind: "償却（返還不要）", amount: "30000", on: Date.new(2025, 10, 31))
    expect(page).to have_content "敷金の償却（返還不要）を記録しました。"

    # 期末残高：120,000 − 50,000 − 30,000 = 40,000
    # 名義書換料その他：償却した 30,000
    visit income_breakdown_path(year: 2025)
    expect(find("dt", text: "名義書換料その他").sibling("dd")).to have_content "30,000円"
    expect(find("dt", text: "保証金・敷金（期末残高）").sibling("dd")).to have_content "40,000円"
    within "#income_breakdown_total" do
      expect(page).to have_content "30,000"
      expect(page).to have_content "40,000"
    end
  end
end
