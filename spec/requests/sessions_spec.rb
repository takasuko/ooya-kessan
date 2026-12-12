require "rails_helper"

RSpec.describe "ログイン・ログアウト", type: :request do
  let(:user) { create(:user, email_address: "owner@example.com", password: "password123", password_confirmation: "password123") }

  describe "GET /session/new" do
    it "ログイン画面が表示される" do
      get new_session_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("ログインする")
    end

    it "ログイン済みなら、ホームへ移動する" do
      sign_in_as(user)
      get new_session_path
      expect(response).to redirect_to(income_breakdown_path)
    end
  end

  describe "POST /session" do
    it "正しいメールアドレスとパスワードでログインでき、ホームへ移動する" do
      sign_in_as(user)
      expect(response).to redirect_to(income_breakdown_url)

      follow_redirect!
      expect(response.body).to include("ログインしました。")
      expect(response.body).to include("ログアウト")
    end

    it "パスワードが違うとログインできない" do
      sign_in_as(user, password: "wrong-password")
      expect(response).to redirect_to(new_session_path)

      follow_redirect!
      expect(response.body).to include("メールアドレスまたはパスワードが正しくありません。")
    end
  end

  describe "DELETE /session" do
    it "ログアウトすると TOP へ移動し、ホームを開けなくなる" do
      sign_in_as(user)

      delete session_path
      expect(response).to redirect_to(root_path)

      follow_redirect!
      expect(response.body).to include("ログアウトしました。")

      get income_breakdown_path
      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "ログインが必要な画面" do
    it "未ログインでホームを開くと、ログイン画面へ移動する" do
      get income_breakdown_path
      expect(response).to redirect_to(new_session_path)
    end

    it "ログイン済みならホームを開ける" do
      sign_in_as(user)
      get income_breakdown_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("不動産所得の収入の内訳")
    end
  end
end
