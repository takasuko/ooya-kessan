class CreateDepositMovements < ActiveRecord::Migration[8.1]
  def change
    # 敷金の動き（受領・返還・償却）
    create_table :deposit_movements do |t|
      # contract_id だけのインデックスは、下の [contract_id, occurred_on] で代わりになるので作らない
      t.references :contract, null: false, foreign_key: true, index: false
      # 月次入力の敷金欄から作った受領なら、その月次入力。⑦ で手で追加したものは空。
      # ユニークにして、1 件の月次入力から作る受領が 2 件以上にならないようにする（二重登録の防止）
      t.references :monthly_entry, null: true, foreign_key: true, index: { unique: true }
      # 0: 受領 / 1: 返還 / 2: 償却
      t.integer :kind, null: false
      # 金額（円）。いつも正の数で保存し、返還・償却は表示や計算のときに引く
      t.integer :amount, null: false
      t.date :occurred_on, null: false
      t.string :memo

      t.timestamps
    end
    add_index :deposit_movements, %i[contract_id occurred_on]
  end
end
