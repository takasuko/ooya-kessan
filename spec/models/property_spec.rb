require "rails_helper"

RSpec.describe Property, type: :model do
  describe "バリデーション" do
    it "物件名・貸家等の別・所在地があれば有効" do
      expect(build(:property)).to be_valid
    end

    it "物件名が空だと無効" do
      property = build(:property, name: "")
      expect(property).to be_invalid
      expect(property.errors[:name]).to include("を入力してください")
    end

    it "所在地が空だと無効" do
      property = build(:property, address: "")
      expect(property).to be_invalid
      expect(property.errors[:address]).to include("を入力してください")
    end

    it "物件名は 100 文字まで有効、101 文字以上だと無効" do
      expect(build(:property, name: "あ" * 100)).to be_valid
      expect(build(:property, name: "あ" * 101)).to be_invalid
    end

    it "所在地は 255 文字まで有効、256 文字以上だと無効" do
      expect(build(:property, address: "あ" * 255)).to be_valid
      expect(build(:property, address: "あ" * 256)).to be_invalid
    end

    it "貸家等の別が空だと無効" do
      property = build(:property, category: nil)
      expect(property).to be_invalid
      expect(property.errors[:category]).to be_present
    end

    it "貸家等の別に決められた値以外を入れると無効（例外にならない）" do
      property = build(:property, category: "castle")
      expect(property).to be_invalid
      expect(property.errors[:category]).to be_present
    end

    it "ユーザーがいないと無効" do
      expect(build(:property, user: nil)).to be_invalid
    end
  end

  describe "貸家等の別（category）" do
    it "6種類の値を持つ" do
      expect(Property.categories.keys).to eq %w[house apartment room_rental land parking other]
    end

    it "日本語の表示名を返す" do
      expect(build(:property, category: :house).human_enum(:category)).to eq "貸家"
      expect(build(:property, category: :parking).human_enum(:category)).to eq "駐車場"
    end

    it "セレクトボックス用の選択肢を日本語で返す" do
      expect(Property.category_options).to eq [
        [ "貸家", "house" ], [ "アパート", "apartment" ], [ "貸間", "room_rental" ],
        [ "貸地", "land" ], [ "駐車場", "parking" ], [ "その他", "other" ]
      ]
    end
  end

  describe "#sorted_rooms" do
    it "部屋番号の順に並べる" do
      property = create(:property)
      create(:room, property: property, number: "201")
      create(:room, property: property, number: "101")
      expect(property.sorted_rooms.map(&:number)).to eq %w[101 201]
    end
  end
end
