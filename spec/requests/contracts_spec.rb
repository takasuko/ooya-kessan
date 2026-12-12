require "rails_helper"

RSpec.describe "入居者（賃貸契約）", type: :request do
  let(:user) { create(:user) }

  def contract_params(room, **overrides)
    { contract: { room_id: room.id, tenant_name: "見本 花子", tenant_address: "",
                  starts_on: "2025-03-01", ends_on: "2027-02-28",
                  moved_in_on: "2025-03-10", moved_out_on: "",
                  monthly_rent: "55000", common_fee: "3000" }.merge(overrides) }
  end

  describe "未ログインのとき" do
    it "一覧を開くと、ログイン画面へ移動する" do
      get contracts_path
      expect(response).to redirect_to(new_session_path)
    end
  end

  context "物件がまだないとき" do
    before { sign_in_as(user) }

    it "一覧を開くと、物件の登録画面へ移動する" do
      get contracts_path
      expect(response).to redirect_to(new_property_path)
    end
  end

  context "物件があるとき" do
    let!(:property) { create(:property, user: user) }
    let!(:room) { create(:room, property: property, number: "101") }

    before { sign_in_as(user) }

    describe "一覧（⑥）" do
      it "入居中を部屋番号の順に表示し、退去済みは別の表に表示する" do
        room103 = create(:room, property: property, number: "103")
        create(:contract, room: room103, tenant_name: "見本 三郎")
        create(:contract, room: room, tenant_name: "見本 一郎", monthly_rent: 55_000, common_fee: 3_000)
        create(:contract, :moved_out, room: room103, tenant_name: "見本 退去")

        get contracts_path
        expect(response).to have_http_status(:ok)

        body = response.body
        current_section, moved_out_section = body.split("退去済み</h2>")
        expect(current_section.index("見本 一郎")).to be < current_section.index("見本 三郎")
        expect(current_section).not_to include("見本 退去")
        expect(moved_out_section).to include("見本 退去")
        # 月額は賃料と共益費の合計
        expect(body).to include("58,000")
      end

      it "敷金残高の列に、残高を表示する年の年末の残高を出す" do
        contract = create(:contract, room: room, tenant_name: "見本 一郎")
        create(:deposit_movement, contract: contract, amount: 110_000, occurred_on: Date.new(2026, 1, 15))
        create(:deposit_movement, :refunded, contract: contract, amount: 30_000, occurred_on: Date.new(2027, 2, 1))

        # 1〜3 月は前の年の年末（2026/12/31）の残高。2027 年の返還はまだ引かない
        travel_to Date.new(2027, 2, 10) do
          get contracts_path
        end
        row = response.body[/<tr id="contract_#{contract.id}".*?<\/tr>/m]
        expect(response.body).to include("敷金残高（2026年末）")
        expect(row).to include("110,000")
      end

      it "退去日が今日以降なら、まだ入居中に表示する" do
        create(:contract, room: room, tenant_name: "見本 退去予定", moved_out_on: Date.current + 30)
        get contracts_path
        current_section = response.body.split("退去済み</h2>").first
        expect(current_section).to include("見本 退去予定")
      end
    end

    describe "新規登録（⑧）" do
      it "登録画面に自分の部屋が選択肢として出る" do
        get new_contract_path
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(%(<option value="#{room.id}">101</option>))
      end

      it "部屋がないときは、部屋の追加を案内する" do
        room.destroy
        get new_contract_path
        expect(response.body).to include("まだ部屋がありません")
      end

      it "登録でき、詳細画面へ移動する" do
        expect { post contracts_path, params: contract_params(room) }.to change(room.contracts, :count).by(1)

        contract = Contract.last
        expect(response).to redirect_to(contract_path(contract))
        expect(contract.tenant_address).to be_nil
        expect(contract.monthly_rent).to eq 55_000

        follow_redirect!
        expect(response.body).to include("見本 花子 さんの契約を登録しました。")
        # 住所が空なので、物件の所在地を表示する
        expect(response.body).to include("#{property.address}（物件の所在地）")
      end

      it "同じ部屋に、時期をずらして 2 件目を登録できる" do
        create(:contract, :moved_out, room: room)
        expect { post contracts_path, params: contract_params(room) }.to change(room.contracts, :count).by(1)
      end

      it "必須項目が空だと登録できず、エラーメッセージが表示される" do
        params = contract_params(room, tenant_name: "", moved_in_on: "")
        expect { post contracts_path, params: params }.not_to change(Contract, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("賃借人の氏名を入力してください")
        expect(response.body).to include("入居日を入力してください")
      end

      it "退去日が入居日より前だと登録できない" do
        params = contract_params(room, moved_out_on: "2025-03-01")
        expect { post contracts_path, params: params }.not_to change(Contract, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("退去日は入居日以降の日付にしてください")
      end
    end

    describe "詳細・編集（⑦）" do
      let!(:contract) { create(:contract, room: room, tenant_name: "見本 一郎") }

      it "詳細画面に契約の内容と、敷金の動きが表示される" do
        get contract_path(contract)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("見本 一郎 さんの契約")
        expect(response.body).to include("敷金の動き")
      end

      it "退去日を登録すると、一覧で退去済みに移る" do
        patch contract_path(contract), params: { contract: { moved_out_on: "2025-06-30" } }
        expect(response).to redirect_to(contract_path(contract))
        expect(contract.reload.moved_out_on).to eq Date.new(2025, 6, 30)

        get contracts_path
        moved_out_section = response.body.split("退去済み</h2>").last
        expect(moved_out_section).to include("見本 一郎")
      end

      it "自分の別の部屋に変更できる" do
        room102 = create(:room, property: property, number: "102")
        patch contract_path(contract), params: { contract: { room_id: room102.id } }
        expect(contract.reload.room).to eq room102
      end

      it "氏名を空にすると保存できず、見出しは保存済みの氏名のまま" do
        patch contract_path(contract), params: { contract: { tenant_name: "" } }
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("賃借人の氏名を入力してください")
        expect(response.body).to include("見本 一郎 さんの契約")
        expect(contract.reload.tenant_name).to eq "見本 一郎"
      end
    end
  end

  describe "他のユーザーのデータ" do
    let!(:property) { create(:property, user: user) }
    let!(:room) { create(:room, property: property, number: "101") }
    let!(:other_room) { create(:room, number: "999") }
    let!(:other_contract) { create(:contract, room: other_room, tenant_name: "他人 次郎") }

    before { sign_in_as(user) }

    it "一覧に表示されない" do
      get contracts_path
      expect(response.body).not_to include("他人 次郎")
    end

    it "詳細画面を開けない（404）" do
      get contract_path(other_contract)
      expect(response).to have_http_status(:not_found)
    end

    it "更新できない（404）" do
      patch contract_path(other_contract), params: { contract: { tenant_name: "書き換え" } }
      expect(response).to have_http_status(:not_found)
      expect(other_contract.reload.tenant_name).to eq "他人 次郎"
    end

    it "登録画面の部屋の選択肢に、他人の部屋が出ない" do
      get new_contract_path
      expect(response.body).not_to include(%(value="#{other_room.id}"))
    end

    it "他人の部屋の id を送っても登録できない" do
      expect { post contracts_path, params: contract_params(other_room) }.not_to change(Contract, :count)
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("部屋を入力してください")
    end

    it "自分の契約を、他人の部屋に付け替えられない" do
      contract = create(:contract, room: room)
      patch contract_path(contract), params: { contract: { room_id: other_room.id } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(contract.reload.room).to eq room
    end
  end
end
