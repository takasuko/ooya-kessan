require "rails_helper"

# シナリオ 2：同じ部屋で、同じ月に退去と入居がある（入居者の入れ替わり）
RSpec.describe "入居者の入れ替わり", type: :system do
  let(:user) { create(:user) }
  let(:property) { create(:property, user: user) }
  let(:room) { create(:room, property: property, number: "201") }
  # 3/15 に退去する入居者と、3/16 に入居する入居者（架空）
  let!(:leaving) do
    create(:contract, room: room, tenant_name: "架空 四郎",
                      starts_on: Date.new(2023, 4, 1), ends_on: Date.new(2025, 3, 31),
                      moved_in_on: Date.new(2023, 4, 1), moved_out_on: Date.new(2025, 3, 15),
                      monthly_rent: 64_000, common_fee: 3_000)
  end
  let!(:coming) do
    create(:contract, room: room, tenant_name: "見本 由美",
                      starts_on: Date.new(2025, 3, 16), ends_on: Date.new(2027, 3, 15),
                      moved_in_on: Date.new(2025, 3, 16), moved_out_on: nil,
                      monthly_rent: 65_000, common_fee: 3_000)
  end

  before { sign_in_via_form(user) }

  it "月次入力が 2 行になり、収入の内訳でも 2 行になる" do
    visit monthly_report_path(month: "2025-03")

    # 同じ部屋の 2 人が、別々の行に並ぶ
    expect(page).to have_css("tbody tr", count: 2)
    within_monthly_row(leaving) do
      expect(page).to have_content "架空 四郎"
      expect(page).to have_content "退去"
      fill_in "201 賃料", with: "31000"
      fill_in "201 共益費", with: "1500"
    end
    within_monthly_row(coming) do
      expect(page).to have_content "見本 由美"
      expect(page).to have_content "入居"
      fill_in "201 賃料", with: "33500"
      fill_in "201 共益費", with: "1500"
      fill_in "201 礼金・更新料", with: "65000"
    end
    click_button "この内容で登録"
    expect(page).to have_content "2025年3月分を保存しました。"

    visit income_breakdown_path(year: 2025)
    expect(page).to have_css("#income_breakdown_table tbody tr", count: 2)
    within breakdown_row(leaving) do
      expect(page).to have_content "架空 四郎（201）"
      expect(page).to have_content "32,500" # 年額：31,000 + 1,500
    end
    within breakdown_row(coming) do
      expect(page).to have_content "見本 由美（201）"
      expect(page).to have_content "35,000" # 年額：33,500 + 1,500
      expect(page).to have_content "65,000" # 礼金
    end
  end
end
