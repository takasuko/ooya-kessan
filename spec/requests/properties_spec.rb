require "rails_helper"

RSpec.describe "物件", type: :request do
  let(:user) { create(:user) }
  let(:valid_params) { { property: { name: "サンプルハイツ", category: "apartment", address: "東京都架空区見本町1-2-3" } } }

  describe "未ログインのとき" do
    it "物件・部屋の画面を開くと、ログイン画面へ移動する" do
      get property_path
      expect(response).to redirect_to(new_session_path)
    end

    it "物件を登録できない" do
      expect { post property_path, params: valid_params }.not_to change(Property, :count)
      expect(response).to redirect_to(new_session_path)
    end
  end

  context "物件がまだないとき" do
    before { sign_in_as(user) }

    it "物件・部屋の画面を開くと、登録画面へ移動する" do
      get property_path
      expect(response).to redirect_to(new_property_path)
    end

    it "登録画面が表示される" do
      get new_property_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("貸家等の別")
      expect(response.body).to include("アパート")
    end

    it "物件を登録できる" do
      expect { post property_path, params: valid_params }.to change(user.properties, :count).by(1)
      expect(response).to redirect_to(property_path)

      follow_redirect!
      expect(response.body).to include("物件を登録しました。")
      expect(response.body).to include("サンプルハイツ")
      expect(response.body).to include("アパート")
    end

    it "物件名が空だと登録できず、エラーメッセージが表示される" do
      params = { property: valid_params[:property].merge(name: "") }
      expect { post property_path, params: params }.not_to change(Property, :count)
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("物件名を入力してください")
    end

    it "編集画面を開くと、登録画面へ移動する" do
      get edit_property_path
      expect(response).to redirect_to(new_property_path)
    end
  end

  context "物件がすでにあるとき" do
    let!(:property) { create(:property, user: user, name: "サンプルハイツ", category: :apartment) }

    before { sign_in_as(user) }

    it "物件の情報と部屋の一覧が表示される" do
      create(:room, property: property, number: "101", area: 20.28, usage: :residential)
      get property_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("サンプルハイツ")
      expect(response.body).to include("101")
      expect(response.body).to include("20.28")
      expect(response.body).to include("住宅用")
    end

    it "「現在の入居者」列に入居中の氏名を表示し、退去済みは表示しない。入居者がいない部屋は空室" do
      room = create(:room, property: property, number: "101")
      create(:contract, :moved_out, room: room, tenant_name: "見本 退去")
      create(:contract, room: room, tenant_name: "見本 一郎")
      create(:room, property: property, number: "102")

      get property_path
      expect(response.body).to include("現在の入居者")
      expect(response.body).to include("見本 一郎")
      expect(response.body).not_to include("見本 退去")
      expect(response.body).to include("空室")
    end

    it "登録画面を開くと、物件・部屋の画面へ戻る" do
      get new_property_path
      expect(response).to redirect_to(property_path)
    end

    it "2件目の物件は登録できない" do
      expect { post property_path, params: valid_params }.not_to change(Property, :count)
      expect(response).to redirect_to(property_path)
    end

    it "物件の情報を編集できる" do
      patch property_path, params: { property: { name: "見本コーポ", category: "house", address: "大阪府架空市1-1" } }
      expect(response).to redirect_to(property_path)

      property.reload
      expect(property.name).to eq "見本コーポ"
      expect(property).to be_house
      expect(property.address).to eq "大阪府架空市1-1"
    end

    it "所在地を空にすると更新できず、エラーメッセージが表示される" do
      patch property_path, params: { property: { address: "" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("所在地を入力してください")
      expect(property.reload.address).to eq "東京都架空区見本町1-2-3"
    end
  end

  describe "他のユーザーの物件" do
    let(:other_user) { create(:user) }
    let!(:other_property) { create(:property, user: other_user, name: "他人のマンション") }

    before { sign_in_as(user) }

    it "物件・部屋の画面に表示されない" do
      get property_path
      expect(response).to redirect_to(new_property_path)
    end

    it "編集しても他のユーザーの物件は変わらない" do
      patch property_path, params: { property: { name: "書き換え" } }
      expect(other_property.reload.name).to eq "他人のマンション"
    end
  end
end
