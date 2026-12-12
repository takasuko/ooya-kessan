class CreateContracts < ActiveRecord::Migration[8.1]
  def change
    # 入居者 = 賃貸契約。1 つの部屋に、時期をずらして複数の契約が入る（入居者の入れ替わり）
    create_table :contracts do |t|
      t.references :room, null: false, foreign_key: true
      t.string :tenant_name, null: false
      # 空なら、表示のときに物件の所在地を使う
      t.string :tenant_address
      # 契約書上の契約期間
      t.date :starts_on
      t.date :ends_on
      # 実際の入居日・退去日（退去日が空 = 入居中）
      t.date :moved_in_on, null: false
      t.date :moved_out_on
      # 月額賃料・共益費（円）
      t.integer :monthly_rent, null: false, default: 0
      t.integer :common_fee, null: false, default: 0

      t.timestamps
    end
  end
end
