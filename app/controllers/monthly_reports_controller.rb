# ⑤ 月次入力。並べる契約・初期値・保存は MonthlyReport（app/forms/monthly_report.rb）が受け持つ
class MonthlyReportsController < ApplicationController
  before_action :set_property
  before_action :set_monthly_report

  def show
  end

  def update
    @monthly_report.assign(rows_params)

    if @monthly_report.save
      redirect_to monthly_report_path(month: @monthly_report.month_param),
                  notice: "#{helpers.japanese_month(@monthly_report.month)}分を保存しました。"
    else
      render :show, status: :unprocessable_content
    end
  end

  private

  # 契約は部屋に、部屋は物件に属するので、先に物件を登録してもらう
  def set_property
    @property = current_property
    redirect_to new_property_path, alert: "先に物件を登録してください。" unless @property
  end

  # 月の指定がない・形が正しくないときは、前の月を開く
  def set_monthly_report
    month = MonthlyReport.parse_month(params[:month]) || MonthlyReport.default_month
    @monthly_report = MonthlyReport.new(property: @property, month: month)
    # 月のチップに「登録済み」の印を付けるため
    @registered_months = MonthlyReport.registered_months(@property, month.year)
  end

  # { "契約の id" => { "rent" => "55000", ... } } の形。
  # 契約の id は自由なキーなので rows: {} で受け取り、どのキーを読むかは MonthlyReport が決める
  def rows_params
    params.expect(monthly_report: { rows: {} }).fetch(:rows, {})
  end
end
