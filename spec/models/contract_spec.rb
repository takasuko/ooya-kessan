require "rails_helper"

RSpec.describe Contract, type: :model do
  describe "バリデーション" do
    it "部屋・氏名・入居日・金額があれば有効" do
      expect(build(:contract)).to be_valid
    end

    it "部屋がないと無効" do
      contract = build(:contract, room: nil)
      expect(contract).to be_invalid
      expect(contract.errors.full_messages).to include("部屋を入力してください")
    end

    it "同じ部屋に、時期をずらして複数の契約を登録できる" do
      room = create(:room)
      create(:contract, room: room, moved_in_on: Date.new(2024, 1, 15), moved_out_on: Date.new(2025, 6, 30))
      expect(build(:contract, room: room, moved_in_on: Date.new(2025, 8, 20))).to be_valid
    end

    describe "tenant_name" do
      it "空だと無効" do
        contract = build(:contract, tenant_name: "")
        expect(contract).to be_invalid
        expect(contract.errors[:tenant_name]).to include("を入力してください")
      end

      it "空白だけだと無効" do
        expect(build(:contract, tenant_name: "   ")).to be_invalid
      end

      it "101 文字以上だと無効" do
        expect(build(:contract, tenant_name: "あ" * 101)).to be_invalid
      end
    end

    describe "tenant_address" do
      it "空でも有効（空白だけなら nil にそろえる）" do
        contract = build(:contract, tenant_address: "  ")
        expect(contract).to be_valid
        expect(contract.tenant_address).to be_nil
      end

      it "255 文字まで有効、256 文字以上だと無効" do
        expect(build(:contract, tenant_address: "あ" * 255)).to be_valid
        expect(build(:contract, tenant_address: "あ" * 256)).to be_invalid
      end
    end

    describe "契約期間" do
      it "契約期間（至）が（自）より前だと無効" do
        contract = build(:contract, starts_on: Date.new(2024, 1, 1), ends_on: Date.new(2023, 12, 31))
        expect(contract).to be_invalid
        expect(contract.errors.full_messages).to include("契約期間（至）は契約期間（自）以降の日付にしてください")
      end

      it "同じ日なら有効" do
        expect(build(:contract, starts_on: Date.new(2024, 1, 1), ends_on: Date.new(2024, 1, 1))).to be_valid
      end

      it "どちらも空でも有効" do
        expect(build(:contract, starts_on: nil, ends_on: nil)).to be_valid
      end
    end

    describe "入居日・退去日" do
      it "入居日が空だと無効" do
        contract = build(:contract, moved_in_on: nil)
        expect(contract).to be_invalid
        expect(contract.errors[:moved_in_on]).to include("を入力してください")
      end

      it "退去日が入居日より前だと無効" do
        contract = build(:contract, moved_in_on: Date.new(2024, 1, 15), moved_out_on: Date.new(2024, 1, 14))
        expect(contract).to be_invalid
        expect(contract.errors.full_messages).to include("退去日は入居日以降の日付にしてください")
      end

      it "退去日が入居日と同じ日なら有効" do
        expect(build(:contract, moved_in_on: Date.new(2024, 1, 15), moved_out_on: Date.new(2024, 1, 15))).to be_valid
      end
    end

    describe "月額賃料・共益費" do
      it "0 なら有効" do
        expect(build(:contract, monthly_rent: 0, common_fee: 0)).to be_valid
      end

      it "マイナスだと無効" do
        contract = build(:contract, monthly_rent: -1)
        expect(contract).to be_invalid
        expect(contract.errors[:monthly_rent]).to include("は0以上の値にしてください")
      end

      it "小数だと無効" do
        contract = build(:contract, common_fee: "1000.5")
        expect(contract).to be_invalid
        expect(contract.errors[:common_fee]).to include("は整数で入力してください")
      end

      it "空だと無効" do
        expect(build(:contract, monthly_rent: nil)).to be_invalid
      end

      it "上限（1 億円）以上だと無効" do
        expect(build(:contract, monthly_rent: Contract::MAX_AMOUNT)).to be_invalid
      end
    end
  end

  describe "#display_address" do
    it "賃借人の住所があれば、それを返す" do
      contract = build(:contract, tenant_address: "大阪府架空市見本町4-5-6")
      expect(contract.display_address).to eq "大阪府架空市見本町4-5-6"
    end

    it "賃借人の住所が空なら、物件の所在地を返す" do
      contract = build(:contract, tenant_address: "")
      expect(contract.display_address).to eq contract.room.property.address
    end
  end

  describe "#monthly_total" do
    it "月額賃料と共益費の合計を返す" do
      expect(build(:contract, monthly_rent: 55_000, common_fee: 3_000).monthly_total).to eq 58_000
    end
  end

  describe "入居中・退去済み" do
    let(:today) { Date.new(2025, 7, 1) }
    let!(:living) { create(:contract, moved_out_on: nil) }
    let!(:leaving_today) { create(:contract, moved_out_on: today) }
    let!(:leaving_later) { create(:contract, moved_out_on: Date.new(2025, 12, 31)) }
    let!(:moved_out) { create(:contract, moved_out_on: Date.new(2025, 6, 30)) }

    it "退去日が空・今日・今日より後なら入居中" do
      expect(Contract.current(today)).to contain_exactly(living, leaving_today, leaving_later)
      expect(leaving_later.current?(today)).to be true
    end

    it "退去日が今日より前なら退去済み" do
      expect(Contract.moved_out(today)).to contain_exactly(moved_out)
      expect(moved_out.current?(today)).to be false
    end
  end

  describe ".sorted" do
    it "部屋番号の順、同じ部屋では入居日の順に並ぶ" do
      property = create(:property)
      room101 = create(:room, property: property, number: "101")
      room102 = create(:room, property: property, number: "102")
      later = create(:contract, room: room101, moved_in_on: Date.new(2025, 8, 20))
      second_room = create(:contract, room: room102, moved_in_on: Date.new(2024, 1, 1))
      earlier = create(:contract, room: room101, moved_in_on: Date.new(2024, 1, 15))

      expect(Contract.sorted).to eq [ earlier, later, second_room ]
    end
  end

  describe ".active_during" do
    let(:month) { Date.new(2026, 11, 1) }

    it "その月に 1 日でも入居していた契約を返す" do
      living = create(:contract, moved_in_on: Date.new(2024, 1, 15), moved_out_on: nil)
      moved_in_last_day = create(:contract, moved_in_on: Date.new(2026, 11, 30))
      moved_out_first_day = create(:contract, moved_in_on: Date.new(2024, 1, 15), moved_out_on: Date.new(2026, 11, 1))
      moved_out_later = create(:contract, moved_in_on: Date.new(2024, 1, 15), moved_out_on: Date.new(2027, 3, 31))
      create(:contract, moved_in_on: Date.new(2026, 12, 1)) # 翌月に入居
      create(:contract, moved_in_on: Date.new(2024, 1, 15), moved_out_on: Date.new(2026, 10, 31)) # 前月に退去

      expect(Contract.active_during(month))
        .to contain_exactly(living, moved_in_last_day, moved_out_first_day, moved_out_later)
    end

    it "同じ月に入居者が入れ替わった部屋は、2 件とも返す" do
      room = create(:room)
      before = create(:contract, room: room, moved_in_on: Date.new(2024, 1, 15), moved_out_on: Date.new(2026, 11, 10))
      after = create(:contract, room: room, moved_in_on: Date.new(2026, 11, 20))

      expect(Contract.active_during(month)).to contain_exactly(before, after)
    end
  end

  describe "#deposit_balance_on" do
    let(:contract) { create(:contract) }

    before do
      create(:deposit_movement, contract: contract, amount: 110_000, occurred_on: Date.new(2024, 1, 15))
      create(:deposit_movement, :refunded, contract: contract, amount: 70_000, occurred_on: Date.new(2025, 7, 25))
      create(:deposit_movement, :forfeited, contract: contract, amount: 40_000, occurred_on: Date.new(2025, 7, 25))
    end

    it "指定した日までの 受領 − 返還 − 償却 を返す" do
      expect(contract.deposit_balance_on(Date.new(2024, 12, 31))).to eq 110_000
      expect(contract.deposit_balance_on(Date.new(2025, 7, 24))).to eq 110_000
      expect(contract.deposit_balance_on(Date.new(2025, 7, 25))).to eq 0
    end

    it "翌年に返還を記録しても、前の年末の残高は変わらない" do
      contract2 = create(:contract)
      create(:deposit_movement, contract: contract2, amount: 55_000, occurred_on: Date.new(2025, 3, 1))
      create(:deposit_movement, :refunded, contract: contract2, amount: 55_000, occurred_on: Date.new(2026, 2, 10))

      expect(contract2.deposit_balance_on(Date.new(2025, 12, 31))).to eq 55_000
      expect(contract2.deposit_balance_on(Date.new(2026, 12, 31))).to eq 0
    end

    it "敷金の動きがなければ 0" do
      expect(create(:contract).deposit_balance_on(Date.new(2026, 12, 31))).to eq 0
    end

    it "読み込み済みの敷金の動きを使い、SQL を発行しない（一覧の N+1 対策）" do
      loaded = Contract.includes(:deposit_movements).find(contract.id)
      queries = []
      callback = ->(*, payload) { queries << payload[:sql] unless payload[:name] == "SCHEMA" }
      ActiveSupport::Notifications.subscribed(callback, "sql.active_record") do
        loaded.deposit_balance_on(Date.new(2025, 12, 31))
      end
      expect(queries).to be_empty
    end
  end
end
