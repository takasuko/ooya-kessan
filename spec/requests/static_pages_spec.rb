require "rails_helper"

RSpec.describe "静的ページ", type: :request do
  describe "GET /" do
    it "未ログインで TOP を開け、ゲスト用のヘッダーが表示される" do
      get root_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("新規登録（無料）")
      expect(response.body).not_to include("ログアウト")
    end

    it "ログイン済みなら、ホームへ移動する" do
      sign_in_as(create(:user))

      get root_path
      expect(response).to redirect_to(income_breakdown_path)
    end
  end

  describe "GET /terms" do
    it "未ログインで利用規約を開け、ゲスト用のヘッダーが表示される" do
      get terms_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("利用規約")
      expect(response.body).to include("プライバシーポリシー")
      expect(response.body).not_to include("ログアウト")
    end

    it "ログイン済みでも利用規約を開け、ログイン後のヘッダーが表示される" do
      sign_in_as(create(:user))

      get terms_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("ログアウト")
      expect(response.body).to include("月次入力")
    end
  end
end
