# ⑤ 月次入力の 1 か月分（契約ごとの行の集まり）を扱うフォームオブジェクト。
# 次のことをコントローラーの代わりに受け持つ。
# - その月に並べる契約を選ぶ
# - 入力欄の初期値を決める（保存済みの値 → 前月の値 → 契約の月額）
# - 送られてきた値を行に入れ、全行をまとめて検証・保存する（敷金欄は deposit_movements の受領にする）
class MonthlyReport
  extend ActiveModel::Translation

  # 月を URL に入れるときの形（例：2026-11）。<input type="month"> の値と同じ形
  MONTH_FORMAT = "%Y-%m".freeze
  MONTH_PATTERN = /\A(\d{4})-(\d{1,2})\z/

  attr_reader :property, :month, :rows, :errors

  # "2026-11" を 2026/11/1 の Date にする。形が正しくなければ nil
  def self.parse_month(value)
    match = MONTH_PATTERN.match(value.to_s.strip)
    return nil unless match

    year = match[1].to_i
    month = match[2].to_i
    return nil unless (2000..2100).cover?(year) && (1..12).cover?(month)

    Date.new(year, month, 1)
  end

  def self.format_month(date)
    date.strftime(MONTH_FORMAT)
  end

  # 月を指定しないときに開く月。報告書は翌月に届くので、前の月にする
  def self.default_month(today = Date.current)
    today.prev_month.beginning_of_month
  end

  # 指定した年のうち、月次入力が 1 件でも保存されている月（その月の 1 日の配列）
  def self.registered_months(property, year)
    MonthlyEntry.joins(contract: :room)
                .where(rooms: { property_id: property.id })
                .where(target_month: Date.new(year, 1, 1)..Date.new(year, 12, 31))
                .distinct
                .pluck(:target_month)
  end

  def initialize(property:, month:)
    @property = property
    @month = month.beginning_of_month
    @errors = ActiveModel::Errors.new(self)
    @rows = build_rows
  end

  # その月の月次入力が 1 件でも保存されているか（「登録済み」の表示に使う）
  def registered?
    rows.any? { |row| row.entry.persisted? }
  end

  def month_param
    self.class.format_month(month)
  end

  # 送られてきた値を行に入れる。rows_params は { "契約の id" => { "rent" => "55000", ... } } の形。
  # 行はサーバー側で決めた契約だけなので、他のユーザーの契約の id が送られてきても無視される
  def assign(rows_params)
    rows.each do |row|
      row_params = rows_params[row.contract.id.to_s]
      row.assign(row_params) if row_params
    end
  end

  # 全行を検証し、1 行でも不正があれば何も保存しない
  def save
    return false unless rows.map(&:valid?).all?

    ActiveRecord::Base.transaction { rows.each(&:save!) }
    true
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
    # 同じ月を別の画面から同時に保存したときなど
    errors.add(:base, "保存できませんでした。画面を開き直して、もう一度保存してください。")
    false
  end

  # 照合用の合計（敷金も含めた、報告書の「収入の部」の合計に当たるもの）
  def total
    rows.sum(&:total)
  end

  # 行の値の列ごとの合計（「入力した合計」の行に使う）
  def column_total(attribute)
    rows.sum { |row| row.amount_for(attribute) }
  end

  # この月に並べる契約：この月に入居していた契約と、この月の月次入力をすでに持っている契約。
  # 後者は、あとで入居日・退去日を直して対象外になっても、保存済みの値を画面で見て直せるようにするため
  def contracts
    @contracts ||= begin
      active_ids = property.contracts.active_during(month).pluck(:id)
      entered_ids = MonthlyEntry.for_month(month).where(contract_id: property.contracts.select(:id)).pluck(:contract_id)
      property.contracts.where(id: active_ids | entered_ids).sorted.includes(:room).to_a
    end
  end

  private

  def build_rows
    contract_ids = contracts.map(&:id)
    entries = MonthlyEntry.for_month(month).where(contract_id: contract_ids)
                          .includes(:deposit_movement).index_by(&:contract_id)
    previous_entries = MonthlyEntry.for_month(month.prev_month).where(contract_id: contract_ids)
                                   .index_by(&:contract_id)

    contracts.map do |contract|
      entry = entries[contract.id] || new_entry(contract, previous_entries[contract.id])
      Row.new(contract: contract, entry: entry, month: month)
    end
  end

  # まだその月のデータがない契約の初期値。前月があれば前月の賃料・共益費・駐車料、
  # なければ契約の月額賃料・共益費。礼金・その他・敷金はコピーしない（0 のまま）
  def new_entry(contract, previous_entry)
    initial =
      if previous_entry
        previous_entry.slice(*MonthlyEntry::CARRY_OVER_ATTRIBUTES)
      else
        { rent: contract.monthly_rent, common_fee: contract.common_fee }
      end
    contract.monthly_entries.build(target_month: month, posting_month: month, **initial.symbolize_keys)
  end

  # 月次入力の 1 行（1 契約）
  class Row
    include ActiveModel::Validations

    # 入力欄の名前の順（画面の列の順）
    AMOUNT_FIELDS = %i[rent common_fee parking_fee key_money other_income deposit].freeze

    attr_reader :contract, :entry, :month, :deposit, :posting_month_value

    validates :deposit,
              numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than: Contract::MAX_AMOUNT }

    def self.human_attribute_name(attribute, options = {})
      attribute.to_s == "deposit" ? "敷金" : MonthlyEntry.human_attribute_name(attribute, options)
    end

    def initialize(contract:, entry:, month:)
      @contract = contract
      @entry = entry
      @month = month
      @deposit = entry.deposit_movement&.amount || 0
      @posting_month_value = MonthlyReport.format_month(entry.posting_month)
    end

    # 空欄は 0 にする。計上年月は "2026-11" の形で受け取り、正しくなければ空（エラー）にする
    def assign(row_params)
      MonthlyEntry::AMOUNT_ATTRIBUTES.each do |attribute|
        entry.public_send("#{attribute}=", normalize_amount(row_params[attribute]))
      end
      @deposit = normalize_amount(row_params[:deposit])
      @posting_month_value = row_params[:posting_month].to_s.strip
      entry.posting_month = MonthlyReport.parse_month(@posting_month_value)
    end

    # 行と月次入力の両方を検証し、エラーをこの行にまとめる
    def valid?(context = nil)
      row_valid = super
      entry_valid = entry.valid?
      entry.errors.each { |error| errors.add(error.attribute, error.message) } unless entry_valid
      row_valid && entry_valid
    end

    # 月次入力を保存し、敷金欄の金額で受領を作る・書き換える・消す。
    # 受領は月次入力とひもづいた 1 件だけ（monthly_entry_id がユニーク）なので、同じ月を保存し直しても二重にならない
    def save!
      entry.save!
      movement = entry.deposit_movement
      amount = deposit.to_i

      if amount.positive?
        movement ||= entry.build_deposit_movement(contract: contract, kind: :received)
        # 受領の日付は対象月の 1 日
        movement.update!(amount: amount, occurred_on: entry.target_month)
      elsif movement
        # 敷金欄を 0（空欄）にして保存し直したら、その月の受領を消す
        movement.destroy!
      end
    end

    # 列の値（合計の表示用）。数字でない値は 0 として数える
    def amount_for(attribute)
      value = field_value(attribute)
      value.to_s.match?(/\A\d+\z/) ? value.to_i : 0
    end

    def total
      AMOUNT_FIELDS.sum { |attribute| amount_for(attribute) }
    end

    # 入力欄に出す値。送られてきた値は（エラーで出し直すときのために）入力したままの文字列で返す
    def field_value(attribute)
      return deposit if attribute == :deposit

      if entry.public_send("#{attribute}_came_from_user?")
        entry.public_send("#{attribute}_before_type_cast")
      else
        entry.public_send(attribute)
      end
    end

    # この月に入居・退去したか（「入居」「退去」のバッジ）
    def moved_in_this_month?
      contract.moved_in_on.beginning_of_month == month
    end

    def moved_out_this_month?
      contract.moved_out_on.present? && contract.moved_out_on.beginning_of_month == month
    end

    private

    def normalize_amount(value)
      value.is_a?(String) ? (value.strip.presence || "0") : "0"
    end
  end
end
