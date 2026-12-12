require "rails_helper"
require Rails.root.join("db/seeds/demo_data")

# Bullet（config/environments/test.rb で Bullet.raise = true）で、全画面に N+1 がないことを確かめる。
# N+1 は行が 2 件以上ないと見つからないので、デモデータ（契約 8 件・月次入力・敷金の動き）を使う
RSpec.describe "N+1 の検出（Bullet）", type: :request do
  let(:password) { "password123" }
  let(:user) { User.find_by!(email_address: DemoData::EMAIL) }
  let(:property) { user.properties.first }
  let(:room) { property.rooms.find_by!(number: "201") }

  before do
    travel_to Time.zone.local(2026, 12, 13, 10, 0, 0)
    allow($stdout).to receive(:puts) # seeds のメッセージをテストの出力に混ぜない
    DemoData.call(password)
    sign_in_as(user, password: password)
  end

  it "④ 収入の内訳" do
    [ 2025, 2026 ].each do |year|
      get income_breakdown_path(year: year)
      expect(response).to have_http_status(:ok)
    end
  end

  it "⑤ 月次入力（入れ替わりの月・入居の月・年をまたぐ計上の月）" do
    %w[2025-03 2025-08 2025-12 2026-11].each do |month|
      get monthly_report_path(month: month)
      expect(response).to have_http_status(:ok)
    end
  end

  it "⑤ 月次入力の保存（成功と、エラーで出し直すとき）" do
    contract_ids = property.contracts.active_during(Date.new(2026, 11, 1)).ids
    valid_rows = contract_ids.to_h { |id| [ id.to_s, { rent: "60000", posting_month: "2026-11" } ] }
    patch monthly_report_path(month: "2026-11"), params: { monthly_report: { rows: valid_rows } }
    expect(response).to have_http_status(:redirect)

    invalid_rows = valid_rows.merge(contract_ids.first.to_s => { rent: "abc", posting_month: "2026-11" })
    patch monthly_report_path(month: "2026-11"), params: { monthly_report: { rows: invalid_rows } }
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "⑥ 入居者一覧と ⑦ 入居者の詳細" do
    get contracts_path
    expect(response).to have_http_status(:ok)

    property.contracts.each do |contract|
      get contract_path(contract)
      expect(response).to have_http_status(:ok)
    end
  end

  it "⑦ 入居者の更新と、敷金の動きの追加（エラーで出し直すときも）" do
    contract = property.contracts.find_by!(tenant_name: "試験 花子")

    patch contract_path(contract), params: { contract: { tenant_name: "" } }
    expect(response).to have_http_status(:unprocessable_content)

    post contract_deposit_movements_path(contract),
         params: { deposit_movement: { kind: "refunded", amount: "", occurred_on: "2025-07-25" } }
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "⑧ 入居者の新規登録" do
    get new_contract_path
    expect(response).to have_http_status(:ok)
  end

  it "⑨ 物件・部屋の設定" do
    get property_path
    expect(response).to have_http_status(:ok)
    get edit_property_path
    expect(response).to have_http_status(:ok)
    get new_property_room_path
    expect(response).to have_http_status(:ok)
    get edit_property_room_path(room)
    expect(response).to have_http_status(:ok)
  end

  it "トップページ・利用規約" do
    get root_path
    expect(response).to have_http_status(:ok).or have_http_status(:redirect)
    get terms_path
    expect(response).to have_http_status(:ok)
  end
end
