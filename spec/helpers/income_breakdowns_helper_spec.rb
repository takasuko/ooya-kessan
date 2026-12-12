require "rails_helper"

RSpec.describe IncomeBreakdownsHelper, type: :helper do
  describe "#wareki_year" do
    it "令和の年にする。2019 年は令和元年" do
      expect(helper.wareki_year(2025)).to eq "令和7年"
      expect(helper.wareki_year(2019)).to eq "令和元年"
      expect(helper.wareki_year(2018)).to eq "平成30年"
    end
  end

  describe "#short_wareki_month" do
    it "「R6.3」の形にする。元号が変わった 2019/5/1 で分ける" do
      expect(helper.short_wareki_month(Date.new(2024, 3, 1))).to eq "R6.3"
      expect(helper.short_wareki_month(Date.new(2019, 5, 1))).to eq "R1.5"
      expect(helper.short_wareki_month(Date.new(2019, 4, 30))).to eq "H31.4"
    end
  end

  describe "#contract_period" do
    it "自と至を並べる" do
      contract = build(:contract, starts_on: Date.new(2024, 3, 1), ends_on: Date.new(2026, 2, 28))
      expect(helper.contract_period(contract)).to eq "自R6.3 至R8.2"
    end

    it "至が空なら自だけ" do
      contract = build(:contract, starts_on: Date.new(2024, 3, 1), ends_on: nil)
      expect(helper.contract_period(contract)).to eq "自R6.3"
    end

    it "どちらも空なら空文字" do
      contract = build(:contract, starts_on: nil, ends_on: nil)
      expect(helper.contract_period(contract)).to eq ""
    end
  end

  describe "#breakdown_amount" do
    it "3 桁ごとにカンマを入れ、0 は空欄にする" do
      expect(helper.breakdown_amount(693_000)).to eq "693,000"
      expect(helper.breakdown_amount(0)).to eq ""
    end
  end

  describe "#breakdown_area" do
    it "小数の末尾の 0 を省き、空なら空欄にする" do
      expect(helper.breakdown_area(BigDecimal("20.28"))).to eq "20.28"
      expect(helper.breakdown_area(BigDecimal("20.0"))).to eq "20"
      expect(helper.breakdown_area(nil)).to eq ""
    end
  end
end
