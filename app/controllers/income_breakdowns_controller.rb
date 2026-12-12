# ④ 不動産所得の収入の内訳（ログイン後のホーム）。年は ?year=2025 で指定する。
# 集計は IncomeBreakdown（app/queries/income_breakdown.rb）が受け持つ
class IncomeBreakdownsController < ApplicationController
  def show
    @year = IncomeBreakdown.parse_year(params[:year]) || IncomeBreakdown.default_year
    # 物件がまだないときは、画面で物件の登録へ案内する
    @property = current_property
    @income_breakdown = IncomeBreakdown.new(property: @property, year: @year) if @property
  end
end
