# 入居者（賃貸契約）。1 つの部屋に、時期をずらして複数の契約が入る（入居者の入れ替わり）
class Contract < ApplicationRecord
  # 月額賃料・共益費の上限（DB の integer の範囲を超えてエラー画面にならないようにする）
  MAX_AMOUNT = 100_000_000

  belongs_to :room

  # 前後の空白を除いてから保存する。住所は空なら nil（未入力）にそろえる
  normalizes :tenant_name, with: ->(value) { value.strip }
  normalizes :tenant_address, with: ->(value) { value.strip.presence }

  validates :tenant_name, presence: true, length: { maximum: 100 }
  validates :tenant_address, length: { maximum: 255 }
  validates :moved_in_on, presence: true
  validates :monthly_rent, :common_fee,
            numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than: MAX_AMOUNT }
  validate :ends_on_not_before_starts_on
  validate :moved_out_on_not_before_moved_in_on

  # 入居中：退去日が空、または退去日が今日以降（退去日だけ先に入れた人も入居中に含める）
  scope :current, ->(today = Date.current) { where(moved_out_on: nil).or(where(moved_out_on: today..)) }
  # 退去済み：退去日が今日より前
  scope :moved_out, ->(today = Date.current) { where(moved_out_on: ...today) }
  # 部屋番号の順。同じ部屋の中では入居日の順
  scope :sorted, -> { joins(:room).order("rooms.number", :moved_in_on, :id) }

  def current?(today = Date.current)
    moved_out_on.nil? || moved_out_on >= today
  end

  # 一覧の「月額」。月額賃料と共益費の合計
  def monthly_total
    monthly_rent.to_i + common_fee.to_i
  end

  # 表示用の住所。賃借人の住所が空なら、物件の所在地を使う
  def display_address
    tenant_address.presence || room&.property&.address
  end

  private

  def ends_on_not_before_starts_on
    return if starts_on.blank? || ends_on.blank?

    errors.add(:ends_on, :on_or_after, date: self.class.human_attribute_name(:starts_on)) if ends_on < starts_on
  end

  def moved_out_on_not_before_moved_in_on
    return if moved_in_on.blank? || moved_out_on.blank?

    errors.add(:moved_out_on, :on_or_after, date: self.class.human_attribute_name(:moved_in_on)) if moved_out_on < moved_in_on
  end
end
