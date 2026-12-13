require "rails_helper"

# シナリオ 1：新規登録 → 物件 → 部屋 → 入居者 → 月次入力 → 収入の内訳
# すべて画面から操作する（データは架空）
RSpec.describe "新規登録から収入の内訳まで", type: :system do
  it "画面で登録した月次入力の金額が、収入の内訳に表示される" do
    # 新規登録
    visit new_registration_path
    fill_in "メールアドレス", with: "flow@example.com"
    # 「パスワード（確認）」と区別するため、必須の印（※必須）も含めたラベルの全文で探す
    fill_in "パスワード※必須", with: "password123"
    fill_in "パスワード（確認）", with: "password123"
    click_button "登録する"
    expect(page).to have_content "ユーザー登録が完了しました。"
    expect(page).to have_content "まず、物件と部屋を登録してください。"

    # 物件の登録
    click_link "物件を登録する"
    fill_in "物件名", with: "テストハイツ"
    select "アパート", from: "貸家等の別"
    fill_in "所在地", with: "東京都架空区見本町9-9-9"
    click_button "保存する"
    expect(page).to have_content "物件を登録しました。"

    # 部屋の追加
    click_link "部屋を追加"
    fill_in "部屋番号", with: "101"
    fill_in "貸付面積（㎡）", with: "25.5"
    select "住宅用", from: "用途"
    click_button "保存する"
    expect(page).to have_content "部屋「101」を追加しました。"

    # 入居者の登録
    visit new_contract_path
    select "101", from: "部屋"
    fill_in "賃借人の氏名", with: "見本 太郎"
    fill_in "契約期間（自）", with: Date.new(2025, 4, 1)
    fill_in "入居日", with: Date.new(2025, 4, 1)
    fill_in "月額賃料", with: "55000"
    fill_in "共益費", with: "3000"
    click_button "登録する"
    expect(page).to have_content "見本 太郎 さんの契約を登録しました。"

    # 月次入力（2025 年 4 月分）
    visit monthly_report_path(month: "2025-04")
    expect(page).to have_content "月次入力：2025年4月分"
    fill_in "101 賃料", with: "55000"
    fill_in "101 共益費", with: "3000"
    fill_in "101 駐車料", with: "2000"
    click_button "この内容で登録"
    expect(page).to have_content "2025年4月分を保存しました。"

    # 収入の内訳（2025 年分）：賃料 + 共益費 + 駐車料 = 60,000
    visit income_breakdown_path(year: 2025)
    contract = Contract.find_by!(tenant_name: "見本 太郎")
    within breakdown_row(contract) do
      expect(page).to have_content "見本 太郎（101）"
      expect(page).to have_content "60,000"
    end
    within "#income_breakdown_total" do
      expect(page).to have_content "60,000"
    end
  end
end
