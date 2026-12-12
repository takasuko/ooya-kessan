class StaticPagesController < ApplicationController
  # TOP と利用規約は、ログインしていなくても見られる
  allow_unauthenticated_access
  # ログイン済みの人に TOP の「新規登録」「ログイン」ボタンを見せないよう、ホームへ移す
  before_action :redirect_to_home_if_authenticated, only: :top

  def top
  end

  def terms
  end

  private

  def redirect_to_home_if_authenticated
    redirect_to income_breakdown_path if authenticated?
  end
end
