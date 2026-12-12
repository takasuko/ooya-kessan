# 敷金の動き（受領・返還・償却）。
# 月次入力の敷金欄から作った受領は monthly_entry_id を持ち、⑦ で手で追加したものは持たない
class DepositMovement < ApplicationRecord
  belongs_to :contract
  belongs_to :monthly_entry, optional: true

  # 日本語の表示名は config/locales/ja.yml の enums にある
  enum :kind, {
    received: 0,  # 受領
    refunded: 1,  # 返還
    forfeited: 2  # 償却（返還不要）
  }, validate: true

  normalizes :memo, with: ->(value) { value.strip.presence }

  validates :amount, numericality: { only_integer: true, greater_than: 0, less_than: Contract::MAX_AMOUNT }
  validates :occurred_on, presence: true
  validates :memo, length: { maximum: 255 }
  validate :monthly_entry_only_for_received

  # ⑦ で手で追加したもの（⑦ から削除できる）
  scope :manual, -> { where(monthly_entry_id: nil) }
  # 日付の順。同じ日なら登録した順
  scope :sorted, -> { order(:occurred_on, :id) }

  # 敷金残高を表示する日。確定申告の時期（1〜3月）は前の年の 12/31、それ以外は今年の 12/31
  def self.balance_date(today = Date.current)
    year = today.month <= 3 ? today.year - 1 : today.year
    Date.new(year, 12, 31)
  end

  # セレクトボックス用の [日本語の表示名, キー] の配列
  def self.kind_options
    kinds.keys.map { |key| [ human_enum_name(:kind, key), key ] }
  end

  def from_monthly_entry?
    monthly_entry_id.present?
  end

  # 残高への影響。受領は +、返還・償却は −
  def signed_amount
    received? ? amount : -amount
  end

  private

  # 月次入力から作るのは受領だけ
  def monthly_entry_only_for_received
    errors.add(:kind, :invalid) if monthly_entry_id.present? && !received?
  end
end
