# 入居者（賃貸契約）の画面。⑥ 一覧・⑦ 詳細・編集（1 画面）・⑧ 新規登録
class ContractsController < ApplicationController
  before_action :set_property
  before_action :set_contract, only: %i[ show update ]
  before_action :set_rooms, only: %i[ show new create update ]
  before_action :set_deposit_movements, only: %i[ show update ]

  def index
    # 敷金残高を Ruby で計算するので、敷金の動きもまとめて読み込む（N+1 を避ける）
    contracts = @property.contracts.sorted.includes(:room, :deposit_movements)
    @current_contracts = contracts.current
    @moved_out_contracts = contracts.moved_out
    @balance_date = DepositMovement.balance_date
  end

  def show
  end

  def new
    @contract = Contract.new
  end

  def create
    @contract = Contract.new
    assign_contract_attributes

    if @contract.save
      redirect_to contract_path(@contract), notice: "#{@contract.tenant_name} さんの契約を登録しました。"
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    assign_contract_attributes

    if @contract.save
      redirect_to contract_path(@contract), notice: "#{@contract.tenant_name} さんの契約を保存しました。"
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

  # 自分の物件の契約の中から探す。他のユーザーの契約の id なら見つからず 404 になる
  def set_contract
    @contract = @property.contracts.find(params[:id])
  end

  # 部屋のセレクトボックスの選択肢（自分の物件の部屋だけ）
  def set_rooms
    @rooms = @property.sorted_rooms
  end

  # ⑦ の敷金の動きの一覧と、追加フォームの初期値（今日・返還）
  def set_deposit_movements
    @deposit_movements = @contract.deposit_movements.sorted
    @deposit_movement = DepositMovement.new(occurred_on: Date.current, kind: :refunded)
  end

  # room_id はそのまま使わず、自分の物件の部屋の中から探して入れる。
  # 他のユーザーの部屋の id を送っても見つからない（nil）ので、「部屋を入力してください」になる
  def assign_contract_attributes
    attributes = contract_params
    room_given = attributes.key?(:room_id)
    room_id = attributes.delete(:room_id)

    @contract.assign_attributes(attributes)
    @contract.room = @property.rooms.find_by(id: room_id) if room_given
  end

  def contract_params
    params.expect(contract: %i[ room_id tenant_name tenant_address starts_on ends_on
                                moved_in_on moved_out_on monthly_rent common_fee ])
  end
end
