class RegistrationsController < ApplicationController
  allow_unauthenticated_access
  before_action :redirect_if_authenticated, only: :new

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)

    if @user.save
      # 登録できたら、そのままログイン状態にする
      start_new_session_for @user
      redirect_to income_breakdown_path, notice: "ユーザー登録が完了しました。"
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def user_params
    params.expect(user: %i[ email_address password password_confirmation ])
  end
end
