require "rails_helper"

# 金額・名前はすべて架空のもの
RSpec.describe IncomeBreakdown do
  let(:user) { create(:user) }
  let(:property) { create(:property, user: user, category: :apartment, address: "東京都架空区見本町1-2-3") }
  let(:room101) { create(:room, property: property, number: "101", area: 20.28) }
  let(:room102) { create(:room, property: property, number: "102", area: 20.28) }
  let(:room103) { create(:room, property: property, number: "103", area: 20.83) }

  # 月次入力をまとめて作る。months は 1〜12 の月の番号。posting_month を変えたいときは posting_months で上書きする
  def create_entries(contract, year:, months:, posting_months: {}, **amounts)
    months.each do |number|
      target = Date.new(year, number, 1)
      create(:monthly_entry, contract: contract, target_month: target,
                             posting_month: posting_months.fetch(number, target), **amounts)
    end
  end

  def breakdown(year = 2025)
    described_class.new(property: property, year: year)
  end

  def row_for(contract, year = 2025)
    breakdown(year).rows.find { |row| row.contract == contract }
  end

  describe "1 年分（2025 年）の集計" do
    # 101：1 年を通して入居。12 月分は翌年 1 月の計上に直した
    let!(:tenant101) do
      create(:contract, room: room101, tenant_name: "見本 一郎", moved_in_on: Date.new(2024, 3, 1),
                        starts_on: Date.new(2024, 3, 1), ends_on: Date.new(2026, 2, 28),
                        monthly_rent: 55_000, common_fee: 3_000)
    end
    # 103：6 月に入れ替わり。旧入居者は 6/15 に退去し、新入居者が 6/20 に入居した
    let!(:old_tenant103) do
      create(:contract, room: room103, tenant_name: "見本 二郎", moved_in_on: Date.new(2024, 1, 10),
                        moved_out_on: Date.new(2025, 6, 15), monthly_rent: 55_000, common_fee: 3_000)
    end
    let!(:new_tenant103) do
      create(:contract, room: room103, tenant_name: "見本 三子", moved_in_on: Date.new(2025, 6, 20),
                        starts_on: Date.new(2025, 6, 20), ends_on: nil, monthly_rent: 55_000, common_fee: 3_000)
    end
    # 102：12/28 に退去し、敷金の返還は翌年 1 月
    let!(:tenant102) do
      create(:contract, room: room102, tenant_name: "見本 四郎", moved_in_on: Date.new(2023, 4, 1),
                        moved_out_on: Date.new(2025, 12, 28), monthly_rent: 60_000, common_fee: 0)
    end

    before do
      create_entries(tenant101, year: 2025, months: 1..12, posting_months: { 12 => Date.new(2026, 1, 1) },
                                rent: 55_000, common_fee: 3_000, parking_fee: 5_000)

      create_entries(old_tenant103, year: 2025, months: 1..5, rent: 55_000, common_fee: 3_000)
      create_entries(old_tenant103, year: 2025, months: [ 6 ], rent: 27_500, common_fee: 1_500)
      create(:deposit_movement, contract: old_tenant103, amount: 110_000, occurred_on: Date.new(2024, 1, 10))
      create(:deposit_movement, :refunded, contract: old_tenant103, amount: 70_000, occurred_on: Date.new(2025, 7, 10))
      create(:deposit_movement, :forfeited, contract: old_tenant103, amount: 40_000, occurred_on: Date.new(2025, 7, 10))

      create_entries(new_tenant103, year: 2025, months: [ 6 ], rent: 20_000, common_fee: 1_000, key_money: 55_000)
      create_entries(new_tenant103, year: 2025, months: 7..12, rent: 55_000, common_fee: 3_000)
      create(:deposit_movement, contract: new_tenant103, amount: 55_000, occurred_on: Date.new(2025, 6, 1))

      create_entries(tenant102, year: 2025, months: 1..12, rent: 60_000, common_fee: 0)
      create(:deposit_movement, contract: tenant102, amount: 60_000, occurred_on: Date.new(2023, 4, 1))
      create(:deposit_movement, :refunded, contract: tenant102, amount: 60_000, occurred_on: Date.new(2026, 1, 15))
    end

    it "契約ごとに 1 行。部屋番号の順、同じ部屋では入居日の順に並ぶ" do
      expect(breakdown.rows.map(&:contract)).to eq [ tenant101, tenant102, old_tenant103, new_tenant103 ]
    end

    describe "入居者の入れ替わり" do
      it "入れ替わった部屋は 2 行になり、それぞれの年額が正しい" do
        expect(row_for(old_tenant103).annual_rent).to eq (58_000 * 5) + 29_000
        expect(row_for(new_tenant103).annual_rent).to eq 21_000 + (58_000 * 6)
      end

      it "礼金は、受け取った契約の行に入る" do
        expect(row_for(new_tenant103).key_money).to eq 55_000
        expect(row_for(old_tenant103).key_money).to eq 0
      end
    end

    describe "計上年月" do
      it "翌年に計上した金額は、その年に入らない" do
        expect(row_for(tenant101).annual_rent).to eq (55_000 + 3_000 + 5_000) * 11
      end

      it "翌年に計上した金額は、翌年の集計に入る" do
        expect(row_for(tenant101, 2026).annual_rent).to eq 63_000
      end
    end

    describe "賃貸料（月額）" do
      it "契約の 月額賃料 + 共益費 + その年の最後の月次入力の駐車料" do
        expect(row_for(tenant101).monthly_rent).to eq 55_000 + 3_000 + 5_000
      end

      it "月の途中で退去した契約は、最後の月が日割りでも、契約の月額になる" do
        # 退去月（6 月）の月次入力は 27,500 + 1,500 = 29,000 の日割り
        expect(row_for(old_tenant103).monthly_rent).to eq 55_000 + 3_000
      end

      it "月の途中で入居した契約も、入居月の日割りではなく契約の月額になる" do
        expect(row_for(new_tenant103).monthly_rent).to eq 55_000 + 3_000
      end

      it "駐車料は、その年の最後の月次入力の金額を使う" do
        tenant101.monthly_entries.find_by(target_month: Date.new(2025, 11, 1)).update!(parking_fee: 6_000)

        # 12 月分は翌年 1 月の計上なので、2025 年の最後は 11 月分
        expect(row_for(tenant101).monthly_rent).to eq 55_000 + 3_000 + 6_000
      end

      it "その年に月次入力がない契約は、契約の 月額賃料 + 共益費（駐車料は 0）" do
        tenant = create(:contract, room: create(:room, property: property, number: "201"),
                                   moved_in_on: Date.new(2025, 12, 1), monthly_rent: 50_000, common_fee: 2_000)
        create(:deposit_movement, contract: tenant, amount: 50_000, occurred_on: Date.new(2025, 12, 1))

        expect(row_for(tenant).monthly_rent).to eq 52_000
        expect(row_for(tenant).annual_rent).to eq 0
      end
    end

    describe "敷金" do
      it "償却した敷金は「名義書換料その他」に入る" do
        expect(row_for(old_tenant103).other_income).to eq 40_000
      end

      it "前の年に償却した敷金は、その年の「名義書換料その他」に入らない" do
        expect(row_for(old_tenant103, 2026)).to be_nil
      end

      it "期末残高は 12/31 までの 受領 − 返還 − 償却" do
        expect(row_for(old_tenant103).deposit_balance).to eq 0
        expect(row_for(new_tenant103).deposit_balance).to eq 55_000
      end

      it "翌年に返還しても、その年の期末残高は変わらない" do
        expect(row_for(tenant102).deposit_balance).to eq 60_000
      end

      it "翌年は返還したあとの残高になり、計上も残高もなければ行に出ない" do
        expect(row_for(tenant102, 2026)).to be_nil
      end

      it "その年に計上がなくても、年末に敷金が残っている契約は行に出る" do
        expect(row_for(new_tenant103, 2026)).to have_attributes(annual_rent: 0, key_money: 0, other_income: 0,
                                                                deposit_balance: 55_000, monthly_rent: 58_000)
      end
    end

    describe "#total" do
      it "合計の行は、各行の和になる" do
        rows = breakdown.rows
        expect(breakdown.total).to have_attributes(
          annual_rent: rows.sum(&:annual_rent),
          key_money: rows.sum(&:key_money),
          other_income: rows.sum(&:other_income),
          deposit_balance: rows.sum(&:deposit_balance)
        )
      end

      it "架空の 1 年分の決算書の数字を再現できる" do
        expect(breakdown.total).to have_attributes(
          annual_rent: 693_000 + 319_000 + 369_000 + 720_000,
          key_money: 55_000,
          other_income: 40_000,
          deposit_balance: 55_000 + 60_000
        )
      end
    end

    it "他のユーザーの物件の契約は入らない" do
      other_contract = create(:contract)
      create_entries(other_contract, year: 2025, months: [ 1 ])

      expect(breakdown.rows.map(&:contract)).not_to include(other_contract)
    end

    it "契約が増えても SQL の数は増えない（N+1 にならない）" do
      count_queries = lambda do
        queries = []
        callback = ->(*, payload) { queries << payload[:sql] unless payload[:name] == "SCHEMA" }
        ActiveSupport::Notifications.subscribed(callback, "sql.active_record") do
          result = breakdown
          result.rows
          result.total
        end
        queries.size
      end

      before_count = count_queries.call
      3.times do |index|
        contract = create(:contract, room: create(:room, property: property, number: "30#{index}"))
        create_entries(contract, year: 2025, months: 1..3)
        create(:deposit_movement, contract: contract, occurred_on: Date.new(2025, 1, 1))
      end

      expect(count_queries.call).to eq before_count
    end
  end

  describe "#unregistered_months" do
    let!(:contract) { create(:contract, room: room101, moved_in_on: Date.new(2025, 3, 10)) }

    it "前の年なら 1〜12 月のうち、入居中の契約があって月次入力がない月を返す" do
      create_entries(contract, year: 2025, months: 3..11)

      travel_to Date.new(2026, 2, 10) do
        expect(breakdown(2025).unregistered_months).to eq [ Date.new(2025, 12, 1) ]
      end
    end

    it "今年なら、報告書が届いている先月までを見る" do
      travel_to Date.new(2025, 6, 10) do
        expect(breakdown(2025).unregistered_months).to eq [ 3, 4, 5 ].map { |month| Date.new(2025, month, 1) }
      end
    end

    it "来年以降は空" do
      travel_to Date.new(2025, 6, 10) do
        expect(breakdown(2026).unregistered_months).to be_empty
      end
    end
  end

  describe ".default_year" do
    it "1〜3 月なら前の年" do
      expect(described_class.default_year(Date.new(2026, 3, 31))).to eq 2025
    end

    it "4 月以降なら今年" do
      expect(described_class.default_year(Date.new(2026, 4, 1))).to eq 2026
    end
  end

  describe ".parse_year" do
    it "4 桁の年を数にする" do
      expect(described_class.parse_year("2025")).to eq 2025
      expect(described_class.parse_year(" 2025 ")).to eq 2025
    end

    it "形が正しくない・範囲の外なら nil" do
      [ nil, "", "abc", "25", "2025-01", "1999", "2101" ].each do |value|
        expect(described_class.parse_year(value)).to be_nil, "#{value.inspect} は nil になるはず"
      end
    end
  end

  describe "#year_options" do
    it "最初の入居の年から今年まで、新しい年から並べる" do
      create(:contract, room: room101, moved_in_on: Date.new(2023, 4, 1))

      travel_to Date.new(2026, 2, 10) do
        expect(breakdown(2025).year_options).to eq [ 2026, 2025, 2024, 2023 ]
      end
    end
  end
end
