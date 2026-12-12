class CreateRooms < ActiveRecord::Migration[8.1]
  def change
    create_table :rooms do |t|
      t.references :property, null: false, foreign_key: true
      t.string :number, null: false
      # 貸付面積（㎡）。整数部 6 桁・小数部 2 桁まで
      t.decimal :area, precision: 8, scale: 2
      # 用途（enum。0: 住宅用、1: 住宅用以外）
      t.integer :usage, null: false, default: 0

      t.timestamps
    end
    # 同じ物件の中で部屋番号が重複しないようにする
    add_index :rooms, %i[property_id number], unique: true
  end
end
