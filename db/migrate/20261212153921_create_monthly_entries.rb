class CreateMonthlyEntries < ActiveRecord::Migration[8.1]
  def change
    # 月次入力。管理会社の月次収支報告書「収入の部」の 1 行 = 1 契約 × 1 か月
    create_table :monthly_entries do |t|
      # contract_id だけのインデックスは、下の [contract_id, target_month] で代わりになるので作らない
      t.references :contract, null: false, foreign_key: true, index: false
      # 報告書の対象月（その月の 1 日で保存する）
      t.date :target_month, null: false
      # 計上月（その月の 1 日）。初期値は対象月。年をまたぐ前受けなどのときにずらす
      t.date :posting_month, null: false
      # 金額（円）。空欄は 0 として保存する
      t.integer :rent, null: false, default: 0
      t.integer :common_fee, null: false, default: 0
      t.integer :parking_fee, null: false, default: 0
      # 礼金・更新料
      t.integer :key_money, null: false, default: 0
      t.integer :other_income, null: false, default: 0

      t.timestamps
    end
    # 1 つの契約の 1 か月分は 1 件だけ（同じ月を保存し直したら上書きする）
    add_index :monthly_entries, %i[contract_id target_month], unique: true
  end
end
