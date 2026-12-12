require "rails_helper"

RSpec.describe MonthlyEntry, type: :model do
  describe "バリデーション" do
    it "契約・対象月・計上月・金額があれば有効" do
      expect(build(:monthly_entry)).to be_valid
    end

    it "同じ契約の同じ対象月は 2 件登録できない" do
      entry = create(:monthly_entry)
      duplicate = build(:monthly_entry, contract: entry.contract, target_month: entry.target_month)
      expect(duplicate).to be_invalid
      expect(duplicate.errors[:target_month]).to include("はすでに存在します")
    end

    it "別の月なら同じ契約で登録できる" do
      entry = create(:monthly_entry)
      expect(build(:monthly_entry, contract: entry.contract, target_month: Date.new(2026, 12, 1))).to be_valid
    end

    it "計上年月が空だと無効" do
      entry = build(:monthly_entry, posting_month: nil)
      expect(entry).to be_invalid
      expect(entry.errors.full_messages).to include("計上年月を入力してください")
    end

    it "対象月・計上月が 1 日でないと無効" do
      entry = build(:monthly_entry, target_month: Date.new(2026, 11, 2), posting_month: Date.new(2026, 11, 15))
      expect(entry).to be_invalid
      expect(entry.errors).to include(:target_month, :posting_month)
    end

    MonthlyEntry::AMOUNT_ATTRIBUTES.each do |attribute|
      describe attribute.to_s do
        it "0 は有効" do
          expect(build(:monthly_entry, attribute => 0)).to be_valid
        end

        it "マイナスは無効" do
          expect(build(:monthly_entry, attribute => -1)).to be_invalid
        end

        it "小数は無効" do
          expect(build(:monthly_entry, attribute => "1.5")).to be_invalid
        end

        it "上限以上は無効" do
          expect(build(:monthly_entry, attribute => Contract::MAX_AMOUNT)).to be_invalid
        end
      end
    end
  end

  it "月次入力を消すと、敷金欄から作った受領も消える" do
    entry = create(:monthly_entry)
    create(:deposit_movement, contract: entry.contract, monthly_entry: entry)
    expect { entry.destroy }.to change(DepositMovement, :count).by(-1)
  end
end
