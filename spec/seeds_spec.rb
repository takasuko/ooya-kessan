require "rails_helper"
require Rails.root.join("db/seeds/demo_data")

RSpec.describe "デモデータ（db/seeds.rb）" do
  let(:password) { "password123" }
  let(:user) { User.find_by(email_address: DemoData::EMAIL) }
  let(:property) { user.properties.first }

  # デモ用ユーザーのデータの件数
  def demo_counts
    property = User.find_by!(email_address: DemoData::EMAIL).properties.first
    contracts = property.contracts
    {
      users: User.where(email_address: DemoData::EMAIL).count,
      rooms: property.rooms.count,
      contracts: contracts.count,
      monthly_entries: MonthlyEntry.where(contract_id: contracts.select(:id)).count,
      deposit_movements: DepositMovement.where(contract_id: contracts.select(:id)).count
    }
  end

  before { allow($stdout).to receive(:puts) } # seeds のメッセージをテストの出力に混ぜない

  it "DEMO_USER_PASSWORD がなければ、デモ用ユーザーを作らない" do
    expect(DemoData.call(nil)).to be(false)
    expect(DemoData.call("")).to be(false)
    expect(User.where(email_address: DemoData::EMAIL)).not_to exist
  end

  it "db:seed は環境変数 DEMO_USER_PASSWORD をパスワードにする" do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("DEMO_USER_PASSWORD").and_return(password)

    load Rails.root.join("db/seeds.rb")

    expect(user.authenticate(password)).to be_truthy
  end

  it "架空の物件（アパート 1 棟・6 部屋）と、2025/1〜実行した日の前の月の月次データを作る" do
    # 年をまたいだ 2027/2/10 に実行すると、2027/1 まで作る
    travel_to Date.new(2027, 2, 10) do
      DemoData.call(password)
    end

    expect(property).to be_apartment
    expect(property.rooms.count).to eq(6)
    months = MonthlyEntry.where(contract_id: property.contracts.select(:id)).distinct.pluck(:target_month)
    expect(months.min).to eq(Date.new(2025, 1, 1))
    expect(months.max).to eq(Date.new(2027, 1, 1))
  end

  it "実行した年の収入の内訳に、未登録の月が出ない" do
    travel_to Date.new(2027, 2, 10) do
      DemoData.call(password)

      expect(IncomeBreakdown.new(property: property, year: 2027).unregistered_months).to be_empty
    end
  end

  it "何度実行しても重複せず、作り直す（他のユーザーのデータは消さない）" do
    other_property = create(:property)
    DemoData.call(password)
    first_counts = demo_counts
    first_user_id = user.id

    DemoData.call(password)

    expect(demo_counts).to eq(first_counts)
    expect(User.find_by(email_address: DemoData::EMAIL).id).not_to eq(first_user_id)
    expect(Property.exists?(other_property.id)).to be(true)
  end

  it "入れ替わり・敷金の返還と償却・年をまたぐ計上の例が入っている" do
    DemoData.call(password)
    contracts = property.contracts

    # 201 は 2025 年 3 月に入居者が入れ替わり、月次入力が 2 行になる
    march_rows = MonthlyEntry.for_month(Date.new(2025, 3, 1))
                             .where(contract_id: contracts.joins(:room).where(rooms: { number: "201" }).select(:id))
    expect(march_rows.count).to eq(2)

    # 返還と償却がある
    movements = DepositMovement.where(contract_id: contracts.select(:id))
    expect(movements.refunded).to exist
    expect(movements.forfeited).to exist

    # 2025 年 12 月分を 2026 年 1 月に計上している
    crossing = MonthlyEntry.where(contract_id: contracts.select(:id), target_month: Date.new(2025, 12, 1),
                                  posting_month: Date.new(2026, 1, 1))
    expect(crossing.count).to eq(1)
  end

  it "2025 年の収入の内訳が想定どおりに集計される" do
    DemoData.call(password)
    breakdown = IncomeBreakdown.new(property: property, year: 2025)

    expect(breakdown.rows.size).to eq(8)
    # 3/15 に退去した 201 の入居者は、月額が日割り（32,500）ではなく契約の 64,000 + 3,000
    moved_out_row = breakdown.rows.find { |row| row.contract.tenant_name == "架空 四郎" }
    expect(moved_out_row.monthly_rent).to eq(67_000)
    expect(breakdown.total.to_h).to eq(
      annual_rent: 4_642_500, key_money: 188_000, other_income: 55_000, deposit_balance: 750_000
    )
  end
end
