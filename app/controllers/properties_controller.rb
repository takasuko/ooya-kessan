class PropertiesController < ApplicationController
  # 物件があるのに登録画面を開いたら、設定画面へ戻す（MVP では 1 ユーザー 1 物件）
  before_action :redirect_if_property_exists, only: %i[ new create ]
  # 物件がまだないのに表示・編集を開いたら、登録画面へ移す
  before_action :set_property, only: %i[ show edit update ]

  def show
    # 「現在の入居者」列のために、契約をまとめて読み込んでおく
    @rooms = @property.sorted_rooms.includes(:contracts)
  end

  def new
    @property = Current.user.properties.build
  end

  def create
    @property = Current.user.properties.build(property_params)

    if @property.save
      redirect_to property_path, notice: "物件を登録しました。続けて部屋を追加してください。"
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @property.update(property_params)
      redirect_to property_path, notice: "物件の情報を更新しました。"
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_property
    @property = current_property
    redirect_to new_property_path unless @property
  end

  def redirect_if_property_exists
    redirect_to property_path if current_property
  end

  def property_params
    params.expect(property: %i[ name category address ])
  end
end
