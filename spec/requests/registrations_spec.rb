require "rails_helper"

RSpec.describe "ユーザー登録", type: :request do
  describe "GET /registration/new" do
    it "登録画面が表示される" do
      get new_registration_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("ユーザー登録")
    end

    it "ログイン済みなら、ホームへ移動する" do
      sign_in_as(create(:user))
      get new_registration_path
      expect(response).to redirect_to(income_breakdown_path)
    end
  end

  describe "POST /registration" do
    let(:valid_params) do
      { user: { email_address: "new@example.com", password: "password123", password_confirmation: "password123" } }
    end

    context "入力が正しいとき" do
      it "ユーザーが1人増える" do
        expect { post registration_path, params: valid_params }.to change(User, :count).by(1)
      end

      it "ログイン状態になり、ホームへ移動する" do
        post registration_path, params: valid_params
        expect(response).to redirect_to(income_breakdown_path)

        follow_redirect!
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("ユーザー登録が完了しました。")
        expect(response.body).to include("ログアウト")
      end
    end

    context "メールアドレスがすでに使われているとき" do
      before { create(:user, email_address: "new@example.com") }

      it "登録できず、エラーメッセージが表示される" do
        expect { post registration_path, params: valid_params }.not_to change(User, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("メールアドレスはすでに存在します")
      end
    end

    context "パスワードが確認用と一致しないとき" do
      it "登録できない" do
        params = { user: valid_params[:user].merge(password_confirmation: "different123") }
        expect { post registration_path, params: params }.not_to change(User, :count)
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end
end
