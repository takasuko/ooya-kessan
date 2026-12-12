module ContractsHelper
  # 日付を Figma と同じ「2024/3/1」の形で表示する。空なら空文字
  def slash_date(date)
    date&.strftime("%Y/%-m/%-d").to_s
  end

  # 敷金の動きの金額。返還・償却は「−35,000」のように引く金額として表示する
  def signed_deposit_amount(movement)
    amount = number_with_delimiter(movement.amount)
    movement.received? ? amount : "−#{amount}"
  end

  # ⑦ に年末残高のカードを出す年。入居した年から残高を表示する年まで、新しいほうの 3 年分
  def deposit_balance_years(contract, balance_date = DepositMovement.balance_date)
    last_year = balance_date.year
    first_year = [ contract.moved_in_on.year, last_year - 2 ].max
    first_year > last_year ? [ last_year ] : (first_year..last_year).to_a
  end
end
