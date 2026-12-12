class Room < ApplicationRecord
  belongs_to :property

  # 用途。日本語の表示名は config/locales/ja.yml の enums にある
  enum :usage, {
    residential: 0,    # 住宅用
    non_residential: 1 # 住宅用以外
  }, validate: true

  # 前後の空白を除いてから保存する（" 101" と "101" を同じ部屋番号として扱うため）
  normalizes :number, with: ->(number) { number.strip }

  validates :number, presence: true,
                     length: { maximum: 20 },
                     uniqueness: { scope: :property_id }
  validates :area, numericality: { greater_than: 0, less_than: 1_000_000 }, allow_nil: true

  # セレクトボックス用の [日本語の表示名, キー] の配列
  def self.usage_options
    usages.keys.map { |key| [ human_enum_name(:usage, key), key ] }
  end
end
