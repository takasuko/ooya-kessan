# 月次入力の 1 行（1 契約 × 1 か月）。保存は MonthlyReport（app/forms/monthly_report.rb）からまとめて行う
class MonthlyEntry < ApplicationRecord
  # 金額の列（敷金は deposit_movements に保存するので含めない）
  AMOUNT_ATTRIBUTES = %i[rent common_fee parking_fee key_money other_income].freeze
  # 前月からコピーする列。礼金・更新料とその他は、その月だけの一時的なものなのでコピーしない
  CARRY_OVER_ATTRIBUTES = %i[rent common_fee parking_fee].freeze

  belongs_to :contract
  # 敷金欄から作った受領。月次入力を消すと、一緒に消える
  has_one :deposit_movement, dependent: :destroy

  validates :target_month, presence: true, uniqueness: { scope: :contract_id }
  validates :posting_month, presence: true
  validates(*AMOUNT_ATTRIBUTES,
            numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than: Contract::MAX_AMOUNT })
  validate :months_are_first_day

  # 指定した月の分
  scope :for_month, ->(month) { where(target_month: month.beginning_of_month) }

  private

  # 対象月・計上月は、いつもその月の 1 日で保存する（集計で月ごとにまとめやすくするため）
  def months_are_first_day
    errors.add(:target_month, :invalid) if target_month.present? && target_month.day != 1
    errors.add(:posting_month, :invalid) if posting_month.present? && posting_month.day != 1
  end
end
