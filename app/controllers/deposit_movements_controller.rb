# ⑦ 入居者の詳細にある「敷金の動き」の追加・削除
class DepositMovementsController < ApplicationController
  before_action :set_property
  before_action :set_contract

  def create
    # @contract.deposit_movements.build にすると、保存に失敗したときに
    # 保存していない記録が一覧や残高に混ざるので、別に作ってから contract を入れる
    @deposit_movement = DepositMovement.new(deposit_movement_params)
    @deposit_movement.contract = @contract

    if @deposit_movement.save
      redirect_to contract_path(@contract, anchor: "deposit_movements"),
                  notice: "敷金の#{@deposit_movement.human_enum(:kind)}を記録しました。"
    else
      # ⑦ の画面を、入力した値とエラーつきで出し直す
      @rooms = @property.sorted_rooms
      @deposit_movements = @contract.deposit_movements.sorted
      render "contracts/show", status: :unprocessable_content
    end
  end

  # 手で追加したものだけを削除できる。月次入力から作った受領は見つからず 404 になる（月次入力で直す）
  def destroy
    deposit_movement = @contract.deposit_movements.manual.find(params[:id])
    deposit_movement.destroy!
    redirect_to contract_path(@contract, anchor: "deposit_movements"),
                notice: "敷金の#{deposit_movement.human_enum(:kind)}の記録を削除しました。"
  end

  private

  def set_property
    @property = current_property
    redirect_to new_property_path, alert: "先に物件を登録してください。" unless @property
  end

  # 自分の物件の契約の中から探す。他のユーザーの契約の id なら見つからず 404 になる
  def set_contract
    @contract = @property.contracts.find(params[:contract_id])
  end

  def deposit_movement_params
    params.expect(deposit_movement: %i[ occurred_on kind amount memo ])
  end
end
