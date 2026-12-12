module ContractsHelper
  # 日付を Figma と同じ「2024/3/1」の形で表示する。空なら空文字
  def slash_date(date)
    date&.strftime("%Y/%-m/%-d").to_s
  end
end
