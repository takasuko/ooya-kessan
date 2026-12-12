# ④ 青色申告決算書「不動産所得の収入の内訳」の 1 年分の集計。
# 契約（入居者）ごとに 1 行を作る。同じ部屋で入居者が入れ替わった年は、その部屋が 2 行になる。
#
# - 賃貸料（年額）        ：その年に計上した（posting_month がその年の）賃料 + 共益費 + 駐車料
# - 賃貸料（月額）        ：契約の 月額賃料 + 共益費 + その年に計上した最後の月次入力の駐車料
#                           （日割りが月額に出ないようにする）。その年に月次入力がなければ駐車料は 0
# - 礼金・権利金・更新料  ：その年に計上した礼金・更新料
# - 名義書換料その他      ：その年に計上したその他の収入 + その年に償却した敷金
# - 保証金・敷金（期末残高）：その年の 12/31 までの 受領 − 返還 − 償却
#
# SQL は契約（部屋・物件・敷金の動きと一緒に）と、その年の月次入力の 2 種類だけ。
# 契約が何件あっても SQL の数は増えない（N+1 にならない）
class IncomeBreakdown
  # 1 行分（1 契約）の集計結果
  Row = Data.define(:contract, :monthly_rent, :annual_rent, :key_money, :other_income, :deposit_balance)
  # 合計の行
  Total = Data.define(:annual_rent, :key_money, :other_income, :deposit_balance)

  YEAR_PATTERN = /\A\d{4}\z/
  YEAR_RANGE = (2000..2100)

  attr_reader :property, :year

  # 年を指定しないときに開く年。確定申告の時期（1〜3 月）は前の年、それ以外は今年（敷金残高と同じルール）
  def self.default_year(today = Date.current)
    DepositMovement.balance_date(today).year
  end

  # "2025" を 2025 にする。形が正しくなければ nil
  def self.parse_year(value)
    text = value.to_s.strip
    return nil unless YEAR_PATTERN.match?(text)

    year = text.to_i
    YEAR_RANGE.cover?(year) ? year : nil
  end

  def initialize(property:, year:)
    @property = property
    @year = year
  end

  def first_day
    Date.new(year, 1, 1)
  end

  def last_day
    Date.new(year, 12, 31)
  end

  # 契約ごとの行。その年に計上した金額・償却があるか、年末に敷金が残っている契約だけを出す
  def rows
    @rows ||= contracts.filter_map do |contract|
      entries = entries_by_contract.fetch(contract.id, [])
      forfeited = forfeited_amount(contract)
      balance = contract.deposit_balance_on(last_day)
      next if entries.empty? && forfeited.zero? && balance.zero?

      Row.new(
        contract: contract,
        monthly_rent: monthly_rent(contract, entries),
        annual_rent: entries.sum { |entry| rent_total(entry) },
        key_money: entries.sum(&:key_money),
        other_income: entries.sum(&:other_income) + forfeited,
        deposit_balance: balance
      )
    end
  end

  # 合計の行（各行の和）
  def total
    @total ||= Total.new(
      annual_rent: rows.sum(&:annual_rent),
      key_money: rows.sum(&:key_money),
      other_income: rows.sum(&:other_income),
      deposit_balance: rows.sum(&:deposit_balance)
    )
  end

  # 入居中の契約があるのに、月次入力が 1 件もない月（その月の 1 日の配列）。
  # 今年なら、報告書が届いている先月までを見る
  def unregistered_months(today = Date.current)
    last_month = [ last_day.beginning_of_month, MonthlyReport.default_month(today) ].min
    return [] if last_month < first_day

    registered = MonthlyReport.registered_months(property, year)
    (first_day..last_month).select { |date| date.day == 1 }.select do |month|
      registered.exclude?(month) && contracts.any? { |contract| active_during?(contract, month) }
    end
  end

  # 対象年のセレクトボックスの選択肢（新しい年から）。最初の入居の年から今年まで
  def year_options(today = Date.current)
    first = [ contracts.map { |contract| contract.moved_in_on.year }.min, year, self.class.default_year(today) ].compact.min
    last = [ today.year, year ].max
    last.downto(first).to_a
  end

  # 自分の物件の契約（部屋番号の順）。敷金残高を Ruby で計算するので、敷金の動きもまとめて読み込む
  def contracts
    # 住所が空の契約は物件の所在地を表示する（Contract#display_address）ので、物件も一緒に読み込む
    @contracts ||= property.contracts.sorted.includes({ room: :property }, :deposit_movements).to_a
  end

  private

  # その年に計上した月次入力を、契約ごとにまとめたもの。SQL は 1 回だけ
  def entries_by_contract
    @entries_by_contract ||= MonthlyEntry.where(contract_id: contracts.map(&:id), posting_month: first_day..last_day)
                                         .order(:posting_month, :target_month)
                                         .group_by(&:contract_id)
  end

  # 契約の 月額賃料 + 共益費 に、その年の最後の月次入力（計上年月の順、同じなら対象月の順に並べた最後）の駐車料を足す。
  # 賃料・共益費を月次入力から取らないのは、退去月・入居月の日割りの金額が月額に出ないようにするため。
  # 駐車料は契約に持たないので月次入力から取る。その年に月次入力がなければ 0
  def monthly_rent(contract, entries)
    contract.monthly_total + (entries.last&.parking_fee || 0)
  end

  # 賃貸料に入れる金額：賃料 + 共益費 + 駐車料
  def rent_total(entry)
    entry.rent + entry.common_fee + entry.parking_fee
  end

  # その年に償却した敷金（読み込み済みの敷金の動きから計算する）
  def forfeited_amount(contract)
    contract.deposit_movements.select { |movement| movement.forfeited? && (first_day..last_day).cover?(movement.occurred_on) }
            .sum(&:amount)
  end

  # その月に 1 日でも入居していたか（Contract.active_during と同じ条件を Ruby で判定する）
  def active_during?(contract, month)
    contract.moved_in_on <= month.end_of_month &&
      (contract.moved_out_on.nil? || contract.moved_out_on >= month)
  end
end
