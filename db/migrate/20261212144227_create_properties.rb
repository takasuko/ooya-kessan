class CreateProperties < ActiveRecord::Migration[8.1]
  def change
    create_table :properties do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      # 貸家等の別（enum。値の意味は app/models/property.rb を参照）
      t.integer :category, null: false
      t.string :address, null: false

      t.timestamps
    end
  end
end
