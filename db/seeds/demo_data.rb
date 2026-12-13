# デモ用アカウント（demo@example.com）と、架空の物件・入居者・月次データを作る。
# 講師やレビュアーが本番でログインして、すぐに「収入の内訳」を確認できるようにするためのもの。
#
# - 人名・住所・金額はすべて架空
# - 何度実行しても重複しないように、デモ用ユーザーのデータを消してから作り直す
# - 月次データは 2025 年 1 月〜実行した日の前の月（報告書が届いている月）まで。
#   年をまたいでも「未登録の月」が出ないように、最後の月は実行した日から決める
module DemoData
  EMAIL = "demo@example.com".freeze
  FIRST_MONTH = Date.new(2025, 1, 1)

  PROPERTY = { name: "サンプルハイツ", category: :apartment, address: "東京都架空区見本町1-2-3" }.freeze

  ROOMS = [
    { number: "101", area: 25.50 },
    { number: "102", area: 25.50 },
    { number: "103", area: 30.00 },
    { number: "201", area: 25.50 },
    { number: "202", area: 25.50 },
    { number: "203", area: 30.00 }
  ].freeze

  # 契約（入居者）。
  # - parking_fee：毎月の駐車料
  # - overrides  ：その月だけ金額を変える（日割り・礼金・更新料など）。キーは "2025-03" の形
  # - postings   ：計上月を対象月と変える（年をまたぐ計上）。{ 対象月 => 計上月 }
  # - deposits_in：月次入力の敷金欄で受け取った敷金。{ 対象月 => 金額 }
  # - movements  ：敷金の動きの画面で手で登録したもの（アプリ利用前の受領・返還・償却）
  CONTRACTS = [
    # 101：駐車場も借りている、長く住んでいる入居者
    {
      room: "101", tenant_name: "見本 一郎",
      starts_on: "2023-04-01", ends_on: "2027-03-31", moved_in_on: "2023-04-01",
      monthly_rent: 62_000, common_fee: 3_000, parking_fee: 5_000,
      overrides: { "2025-04" => { key_money: 62_000 } }, # 2 年ごとの更新料
      movements: [ [ :received, 124_000, "2023-04-01", "アプリ利用前に受領" ] ]
    },
    # 102：2025 年 6 月末に退去。敷金の一部を返還し、残りは原状回復費として償却
    {
      room: "102", tenant_name: "試験 花子", tenant_address: "神奈川県架空市見本台4-5-6",
      starts_on: "2022-10-01", ends_on: "2026-09-30", moved_in_on: "2022-10-01", moved_out_on: "2025-06-30",
      monthly_rent: 60_000, common_fee: 3_000,
      movements: [
        [ :received, 120_000, "2022-10-01", "アプリ利用前に受領" ],
        [ :refunded, 80_000, "2025-07-25", "退去精算で返還" ],
        [ :forfeited, 40_000, "2025-07-25", "原状回復費に充当" ]
      ]
    },
    # 102：2025 年 8 月に入居。礼金と敷金を月次入力で受け取る
    {
      room: "102", tenant_name: "例題 次郎",
      starts_on: "2025-08-01", ends_on: "2027-07-31", moved_in_on: "2025-08-01",
      monthly_rent: 61_000, common_fee: 3_000,
      overrides: { "2025-08" => { key_money: 61_000 } },
      deposits_in: { "2025-08" => 122_000 }
    },
    # 103：2025 年 12 月分の家賃を、翌年 1 月に計上する例（年をまたぐ計上）
    {
      room: "103", tenant_name: "仮野 三郎",
      starts_on: "2024-04-01", ends_on: "2026-03-31", moved_in_on: "2024-04-01",
      monthly_rent: 58_000, common_fee: 3_000,
      overrides: { "2026-04" => { key_money: 58_000 } }, # 更新料
      postings: { "2025-12" => "2026-01" },
      movements: [ [ :received, 116_000, "2024-04-01", "アプリ利用前に受領" ] ]
    },
    # 201：2025 年 3 月 15 日に退去。同じ月に次の入居者が入る（3 月は 2 行になる）
    {
      room: "201", tenant_name: "架空 四郎", tenant_address: "埼玉県架空市例題町7-8-9",
      starts_on: "2021-04-01", ends_on: "2025-03-31", moved_in_on: "2021-04-01", moved_out_on: "2025-03-15",
      monthly_rent: 64_000, common_fee: 3_000,
      overrides: { "2025-03" => { rent: 31_000, common_fee: 1_500 } }, # 日割り
      movements: [
        [ :received, 128_000, "2021-04-01", "アプリ利用前に受領" ],
        [ :refunded, 128_000, "2025-04-10", "退去精算で全額返還" ]
      ]
    },
    # 201：2025 年 3 月 16 日に入居（日割り）
    {
      room: "201", tenant_name: "見本 由美",
      starts_on: "2025-03-16", ends_on: "2027-03-15", moved_in_on: "2025-03-16",
      monthly_rent: 65_000, common_fee: 3_000,
      overrides: { "2025-03" => { rent: 33_500, common_fee: 1_500, key_money: 65_000 } }, # 日割り・礼金
      deposits_in: { "2025-03" => 130_000 }
    },
    # 202：その他の収入（鍵交換代）がある入居者
    {
      room: "202", tenant_name: "試作 六郎",
      starts_on: "2024-09-01", ends_on: "2026-08-31", moved_in_on: "2024-09-01",
      monthly_rent: 63_000, common_fee: 3_000,
      overrides: { "2025-10" => { other_income: 15_000 }, "2026-09" => { key_money: 63_000 } },
      movements: [ [ :received, 126_000, "2024-09-01", "アプリ利用前に受領" ] ]
    },
    # 203：2026 年 8 月末に退去し、9 月に敷金を全額返還。その後は空室
    {
      room: "203", tenant_name: "模擬 七海", tenant_address: "千葉県架空市模擬町10-11",
      starts_on: "2023-02-01", ends_on: "2027-01-31", moved_in_on: "2023-02-01", moved_out_on: "2026-08-31",
      monthly_rent: 66_000, common_fee: 3_000,
      movements: [
        [ :received, 132_000, "2023-02-01", "アプリ利用前に受領" ],
        [ :refunded, 132_000, "2026-09-20", "退去精算で全額返還" ]
      ]
    }
  ].freeze

  # password が空なら何もしない（false を返す）。作ったら true を返す
  def self.call(password)
    if password.blank?
      puts "DEMO_USER_PASSWORD が設定されていないので、デモ用ユーザーは作りません。"
      return false
    end

    ActiveRecord::Base.transaction do
      delete_existing
      user = User.create!(email_address: EMAIL, password: password, password_confirmation: password)
      property = user.properties.create!(PROPERTY)
      rooms = ROOMS.to_h { |attributes| [ attributes[:number], property.rooms.create!(attributes) ] }
      CONTRACTS.each { |definition| create_contract(rooms.fetch(definition[:room]), definition) }
    end

    puts "デモ用ユーザー（#{EMAIL}）のデータを作り直しました。"
    true
  end

  # デモ用ユーザーとそのデータを消す。
  # Room・Contract は restrict_with_error（子があると消せない）なので、子から順に消す
  def self.delete_existing
    user = User.find_by(email_address: EMAIL)
    return unless user

    property_ids = user.properties.ids
    room_ids = Room.where(property_id: property_ids).ids
    contract_ids = Contract.where(room_id: room_ids).ids

    DepositMovement.where(contract_id: contract_ids).delete_all
    MonthlyEntry.where(contract_id: contract_ids).delete_all
    Contract.where(id: contract_ids).delete_all
    Room.where(id: room_ids).delete_all
    Property.where(id: property_ids).delete_all
    user.destroy! # ログイン中のセッションも一緒に消える
  end

  def self.create_contract(room, definition)
    contract = room.contracts.create!(
      definition.slice(:tenant_name, :tenant_address, :starts_on, :ends_on,
                       :moved_in_on, :moved_out_on, :monthly_rent, :common_fee)
    )

    Array(definition[:movements]).each do |kind, amount, occurred_on, memo|
      contract.deposit_movements.create!(kind: kind, amount: amount, occurred_on: occurred_on, memo: memo)
    end

    months_for(contract).each { |month| create_entry(contract, definition, month) }
  end

  # 月次データの最後の月：実行した日の前の月（月次入力の初期の月と同じ）
  def self.last_month
    MonthlyReport.default_month
  end

  # 月次データを作る月：2025/1〜前の月 のうち、1 日でも入居していた月
  def self.months_for(contract)
    last_month = [ self.last_month, contract.moved_out_on&.beginning_of_month ].compact.min
    first_month = [ FIRST_MONTH, contract.moved_in_on.beginning_of_month ].max
    months = []
    month = first_month
    while month <= last_month
      months << month
      month = month.next_month
    end
    months
  end

  # 月次入力 1 行。敷金欄の受領は、アプリと同じく monthly_entry_id を付けて作る
  def self.create_entry(contract, definition, month)
    key = month.strftime("%Y-%m")
    posting = definition.fetch(:postings, {})[key]

    entry = contract.monthly_entries.create!(
      target_month: month,
      posting_month: posting ? Date.parse("#{posting}-01") : month,
      rent: contract.monthly_rent,
      common_fee: contract.common_fee,
      parking_fee: definition.fetch(:parking_fee, 0),
      **definition.fetch(:overrides, {}).fetch(key, {})
    )

    deposit = definition.fetch(:deposits_in, {})[key]
    entry.create_deposit_movement!(contract: contract, kind: :received, amount: deposit, occurred_on: month) if deposit
  end
end
