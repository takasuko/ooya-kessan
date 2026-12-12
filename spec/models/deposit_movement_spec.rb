require "rails_helper"

RSpec.describe DepositMovement, type: :model do
  describe "バリデーション" do
    it "契約・種類・金額・日付があれば有効" do
      expect(build(:deposit_movement)).to be_valid
    end

    it "金額が 0 だと無効" do
      movement = build(:deposit_movement, amount: 0)
      expect(movement).to be_invalid
      expect(movement.errors[:amount]).to include("は0より大きい値にしてください")
    end

    it "金額が上限以上だと無効" do
      expect(build(:deposit_movement, amount: Contract::MAX_AMOUNT)).to be_invalid
    end

    it "金額がマイナスだと無効" do
      expect(build(:deposit_movement, amount: -1)).to be_invalid
    end

    it "金額が小数だと無効" do
      expect(build(:deposit_movement, amount: 1.5)).to be_invalid
    end

    it "日付が空だと無効" do
      movement = build(:deposit_movement, occurred_on: nil)
      expect(movement).to be_invalid
      expect(movement.errors.full_messages).to include("日付を入力してください")
    end

    it "種類が決められた値でないと無効" do
      expect(build(:deposit_movement, kind: "unknown")).to be_invalid
    end

    it "メモは 256 文字以上だと無効" do
      expect(build(:deposit_movement, memo: "あ" * 256)).to be_invalid
    end

    it "月次入力から作るものは、受領でないと無効" do
      entry = create(:monthly_entry)
      movement = build(:deposit_movement, :refunded, contract: entry.contract, monthly_entry: entry)
      expect(movement).to be_invalid
      expect(movement.errors).to include(:kind)
    end

    it "1 件の月次入力から作る受領は 1 件だけ（DB のユニーク制約）" do
      entry = create(:monthly_entry)
      create(:deposit_movement, contract: entry.contract, monthly_entry: entry)
      duplicate = build(:deposit_movement, contract: entry.contract, monthly_entry: entry)
      expect { duplicate.save(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe ".balance_date" do
    it "1〜3 月なら、前の年の 12/31" do
      expect(described_class.balance_date(Date.new(2027, 1, 5))).to eq Date.new(2026, 12, 31)
      expect(described_class.balance_date(Date.new(2027, 3, 31))).to eq Date.new(2026, 12, 31)
    end

    it "4 月以降なら、今年の 12/31" do
      expect(described_class.balance_date(Date.new(2027, 4, 1))).to eq Date.new(2027, 12, 31)
      expect(described_class.balance_date(Date.new(2026, 12, 13))).to eq Date.new(2026, 12, 31)
    end
  end

  describe "#signed_amount" do
    it "受領はプラス、返還・償却はマイナス" do
      expect(build(:deposit_movement, amount: 1_000).signed_amount).to eq 1_000
      expect(build(:deposit_movement, :refunded, amount: 1_000).signed_amount).to eq(-1_000)
      expect(build(:deposit_movement, :forfeited, amount: 1_000).signed_amount).to eq(-1_000)
    end
  end
end
