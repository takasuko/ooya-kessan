require "rails_helper"

RSpec.describe Room, type: :model do
  describe "バリデーション" do
    it "部屋番号・貸付面積・用途があれば有効" do
      expect(build(:room)).to be_valid
    end

    describe "number" do
      it "空だと無効" do
        room = build(:room, number: "")
        expect(room).to be_invalid
        expect(room.errors[:number]).to include("を入力してください")
      end

      it "20 文字まで有効、21 文字以上だと無効" do
        expect(build(:room, number: "1" * 20)).to be_valid
        expect(build(:room, number: "1" * 21)).to be_invalid
      end

      it "同じ物件の中で重複すると無効" do
        property = create(:property)
        create(:room, property: property, number: "101")
        room = build(:room, property: property, number: "101")
        expect(room).to be_invalid
        expect(room.errors[:number]).to include("はすでに存在します")
      end

      it "前後の空白を除いてから重複を確認する" do
        property = create(:property)
        create(:room, property: property, number: "101")
        expect(build(:room, property: property, number: " 101 ")).to be_invalid
      end

      it "別の物件なら同じ部屋番号でも有効" do
        create(:room, number: "101")
        expect(build(:room, number: "101")).to be_valid
      end
    end

    describe "area" do
      it "空でも有効" do
        expect(build(:room, area: nil)).to be_valid
      end

      it "0 だと無効" do
        room = build(:room, area: 0)
        expect(room).to be_invalid
        expect(room.errors[:area]).to include("は0より大きい値にしてください")
      end

      it "マイナスだと無効" do
        expect(build(:room, area: -1)).to be_invalid
      end

      it "小数を入れられる" do
        room = create(:room, area: "20.28")
        expect(room.reload.area).to eq BigDecimal("20.28")
      end

      it "数字以外だと無効" do
        room = build(:room, area: "abc")
        expect(room).to be_invalid
        expect(room.errors[:area]).to include("は数値で入力してください")
      end
    end

    describe "usage" do
      it "初期値は住宅用" do
        expect(Room.new.usage).to eq "residential"
      end

      it "決められた値以外を入れると無効（例外にならない）" do
        expect(build(:room, usage: "office")).to be_invalid
      end

      it "日本語の表示名を返す" do
        expect(build(:room, usage: :residential).human_enum(:usage)).to eq "住宅用"
        expect(build(:room, usage: :non_residential).human_enum(:usage)).to eq "住宅用以外"
      end
    end
  end
end
