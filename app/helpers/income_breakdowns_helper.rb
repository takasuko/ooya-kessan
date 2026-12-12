module IncomeBreakdownsHelper
  # 令和の始まり（2019 年 5 月 1 日）。年だけで表すときは、2019 年を令和元年とする（決算書の「令和元年分」と同じ）
  REIWA_START_YEAR = 2019
  REIWA_START_DATE = Date.new(2019, 5, 1)
  HEISEI_START_YEAR = 1989

  # 2025 → 「令和7年」。2019 は「令和元年」
  def wareki_year(year)
    era, number = wareki_era(year)
    "#{era}#{number == 1 ? '元' : number}年"
  end

  # 対象年のセレクトボックスの表示：「2025年（令和7年）」
  def year_option_label(year)
    "#{year}年（#{wareki_year(year)}）"
  end

  # 2024/3/1 → 「R6.3」（Figma・決算書の契約期間の書き方）。
  # 日付は元号が変わった日で分ける（2019/4/1 → 「H31.4」、2019/5/1 → 「R1.5」）
  def short_wareki_month(date)
    if date >= REIWA_START_DATE
      "R#{date.year - REIWA_START_YEAR + 1}.#{date.month}"
    else
      "H#{date.year - HEISEI_START_YEAR + 1}.#{date.month}"
    end
  end

  # 賃貸契約期間：「自R6.3 至R8.3」。至（ends_on）が空なら「自R6.3」だけ
  def contract_period(contract)
    parts = []
    parts << "自#{short_wareki_month(contract.starts_on)}" if contract.starts_on
    parts << "至#{short_wareki_month(contract.ends_on)}" if contract.ends_on
    parts.join(" ")
  end

  # 表の金額。0 は空欄にする（決算書に書かない欄なので）
  def breakdown_amount(amount)
    amount.to_i.zero? ? "" : number_with_delimiter(amount)
  end

  # 貸付面積。20.28 → 「20.28」、20.0 → 「20」。空なら空欄
  def breakdown_area(area)
    return "" if area.blank?

    number_with_precision(area, precision: 2, strip_insignificant_zeros: true)
  end

  private

  # [元号, 何年] を返す。平成より前は扱わない（アプリの対象外）
  def wareki_era(year)
    if year >= REIWA_START_YEAR
      [ "令和", year - REIWA_START_YEAR + 1 ]
    else
      [ "平成", year - HEISEI_START_YEAR + 1 ]
    end
  end
end
