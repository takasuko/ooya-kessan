class RoomsController < ApplicationController
  before_action :set_property
  before_action :set_room, only: %i[ edit update ]

  def new
    @room = @property.rooms.build
  end

  def create
    @room = @property.rooms.build(room_params)

    if @room.save
      redirect_to property_path, notice: "部屋「#{@room.number}」を追加しました。"
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @room.update(room_params)
      redirect_to property_path, notice: "部屋「#{@room.number}」を更新しました。"
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  # 部屋は物件に属するので、先に物件を登録してもらう
  def set_property
    @property = current_property
    redirect_to new_property_path, alert: "先に物件を登録してください。" unless @property
  end

  # 自分の物件の部屋の中から探す。他のユーザーの部屋の id なら見つからず 404 になる
  def set_room
    @room = @property.rooms.find(params[:id])
  end

  def room_params
    params.expect(room: %i[ number area usage ])
  end
end
