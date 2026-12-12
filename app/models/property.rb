class Property < ApplicationRecord
  belongs_to :user
  has_many :rooms, dependent: :destroy
  # 自分の物件の契約だけを取る入口（他のユーザーの契約は、ここからは辿れない）
  has_many :contracts, through: :rooms

  # 青色申告決算書の「貸家等の別」。日本語の表示名は config/locales/ja.yml の enums にある
  enum :category, {
    house: 0,       # 貸家
    apartment: 1,   # アパート
    room_rental: 2, # 貸間
    land: 3,        # 貸地
    parking: 4,     # 駐車場
    other: 5        # その他
  }, validate: true

  validates :name, presence: true, length: { maximum: 100 }
  validates :address, presence: true, length: { maximum: 255 }

  # 部屋番号の昇順で並べた部屋
  def sorted_rooms
    rooms.order(:number)
  end

  # セレクトボックス用の [日本語の表示名, キー] の配列
  def self.category_options
    categories.keys.map { |key| [ human_enum_name(:category, key), key ] }
  end
end
