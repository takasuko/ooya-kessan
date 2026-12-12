require "rails_helper"

RSpec.describe "部屋", type: :request do
  let(:user) { create(:user) }
  let(:valid_params) { { room: { number: "101", area: "20.28", usage: "residential" } } }

  describe "未ログインのとき" do
    it "部屋の追加画面を開くと、ログイン画面へ移動する" do
      get new_property_room_path
      expect(response).to redirect_to(new_session_path)
    end
  end

  context "物件がまだないとき" do
    before { sign_in_as(user) }

    it "部屋の追加画面を開くと、物件の登録画面へ移動する" do
      get new_property_room_path
      expect(response).to redirect_to(new_property_path)
    end

    it "部屋を追加できない" do
      expect { post property_rooms_path, params: valid_params }.not_to change(Room, :count)
      expect(response).to redirect_to(new_property_path)
    end
  end

  context "物件があるとき" do
    let!(:property) { create(:property, user: user) }

    before { sign_in_as(user) }

    it "部屋の追加画面が表示される" do
      get new_property_room_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("住宅用以外")
    end

    it "部屋を追加でき、一覧に表示される" do
      expect { post property_rooms_path, params: valid_params }.to change(property.rooms, :count).by(1)
      expect(response).to redirect_to(property_path)

      follow_redirect!
      expect(response.body).to include("部屋「101」を追加しました。")
      expect(response.body).to include("20.28")
    end

    it "部屋番号が同じ物件で重複すると追加できず、エラーメッセージが表示される" do
      create(:room, property: property, number: "101")
      expect { post property_rooms_path, params: valid_params }.not_to change(Room, :count)
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("部屋番号はすでに存在します")
    end

    it "貸付面積が 0 だと追加できない" do
      params = { room: valid_params[:room].merge(area: "0") }
      expect { post property_rooms_path, params: params }.not_to change(Room, :count)
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("貸付面積（㎡）は0より大きい値にしてください")
    end

    describe "自分の部屋の編集" do
      let!(:room) { create(:room, property: property, number: "101", area: 20.28, usage: :residential) }

      it "編集画面が表示される" do
        get edit_property_room_path(room)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("101")
      end

      it "部屋番号・貸付面積・用途を変更できる" do
        patch property_room_path(room), params: { room: { number: "102", area: "25.5", usage: "non_residential" } }
        expect(response).to redirect_to(property_path)

        room.reload
        expect(room.number).to eq "102"
        expect(room.area).to eq BigDecimal("25.5")
        expect(room).to be_non_residential
      end

      it "部屋番号を空にすると更新できない" do
        patch property_room_path(room), params: { room: { number: "" } }
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("部屋番号を入力してください")
        expect(room.reload.number).to eq "101"
      end
    end
  end

  describe "他のユーザーの部屋" do
    let(:other_room) { create(:room, number: "999", area: 30) }

    before do
      create(:property, user: user)
      sign_in_as(user)
    end

    it "編集画面を開けない（404）" do
      get edit_property_room_path(other_room)
      expect(response).to have_http_status(:not_found)
    end

    it "更新できない（404）" do
      patch property_room_path(other_room), params: { room: { number: "書き換え" } }
      expect(response).to have_http_status(:not_found)
      expect(other_room.reload.number).to eq "999"
    end

    it "自分の物件・部屋の画面に表示されない" do
      other_room
      get property_path
      expect(response.body).not_to include("999")
    end
  end
end
