require "rails_helper"

RSpec.describe "敷金の動き（⑦）", type: :request do
  let(:user) { create(:user) }
  let!(:property) { create(:property, user: user) }
  let!(:room) { create(:room, property: property, number: "101") }
  let!(:contract) { create(:contract, room: room, tenant_name: "見本 一郎", moved_in_on: Date.new(2024, 1, 15)) }

  def movement_params(**overrides)
    { deposit_movement: { occurred_on: "2025-07-25", kind: "refunded", amount: "35000",
                          memo: "退去精算で返還" }.merge(overrides) }
  end

  describe "未ログインのとき" do
    it "追加できず、ログイン画面へ移動する" do
      expect { post contract_deposit_movements_path(contract), params: movement_params }
        .not_to change(DepositMovement, :count)
      expect(response).to redirect_to(new_session_path)
    end
  end

  context "ログインしているとき" do
    before { sign_in_as(user) }

    describe "詳細画面の表示" do
      it "敷金の動き・追加フォーム・年末の残高を表示する" do
        create(:deposit_movement, contract: contract, amount: 55_000, occurred_on: Date.new(2024, 1, 15),
                                  memo: "アプリ利用前に受領")
        create(:deposit_movement, :refunded, contract: contract, amount: 35_000, occurred_on: Date.new(2025, 7, 25))

        travel_to Date.new(2026, 12, 13) do
          get contract_path(contract)
        end
        body = response.body
        expect(body).to include("アプリ利用前に受領")
        expect(body).to include("−35,000")
        expect(body).to include("敷金の動きを追加")
        # 入居 2024 年・残高を出す年 2026 年 → 2024〜2026 年の 3 枚
        expect(body).to include("2024年12月31日の残高")
        expect(body).to include("55,000円")
        expect(body).to include("2026年12月31日の残高")
        expect(body).to include("20,000円")
      end

      it "月次入力から作った受領には削除ボタンを出さず、月次入力へのリンクを出す" do
        entry = create(:monthly_entry, contract: contract, target_month: Date.new(2026, 11, 1))
        movement = create(:deposit_movement, contract: contract, monthly_entry: entry, occurred_on: Date.new(2026, 11, 1))

        get contract_path(contract)
        expect(response.body).to include("2026年11月分の月次入力")
        expect(response.body).not_to include(contract_deposit_movement_path(contract, movement))
      end
    end

    describe "追加" do
      it "返還を記録でき、詳細画面に戻る" do
        expect { post contract_deposit_movements_path(contract), params: movement_params }
          .to change(contract.deposit_movements, :count).by(1)

        expect(contract.deposit_movements.last).to have_attributes(kind: "refunded", amount: 35_000,
                                                                   occurred_on: Date.new(2025, 7, 25),
                                                                   memo: "退去精算で返還", monthly_entry: nil)
        expect(response).to redirect_to(contract_path(contract, anchor: "deposit_movements"))
        follow_redirect!
        expect(response.body).to include("敷金の返還を記録しました。")
      end

      it "アプリ利用前の受領も記録できる" do
        post contract_deposit_movements_path(contract), params: movement_params(kind: "received")
        expect(contract.deposit_movements.last).to be_received
      end

      it "金額・日付が正しくないと記録できず、エラーを表示する" do
        expect { post contract_deposit_movements_path(contract), params: movement_params(amount: "0", occurred_on: "") }
          .not_to change(DepositMovement, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("金額は0より大きい値にしてください")
        expect(response.body).to include("日付を入力してください")
        # 保存していない記録は、表に混ざらない
        expect(response.body).to include("まだ記録がありません")
      end
    end

    describe "削除" do
      it "手で追加したものは削除できる" do
        movement = create(:deposit_movement, :refunded, contract: contract)
        expect { delete contract_deposit_movement_path(contract, movement) }
          .to change(DepositMovement, :count).by(-1)
        expect(response).to redirect_to(contract_path(contract, anchor: "deposit_movements"))
      end

      it "月次入力から作った受領は削除できない（404）" do
        entry = create(:monthly_entry, contract: contract, target_month: Date.new(2026, 11, 1))
        movement = create(:deposit_movement, contract: contract, monthly_entry: entry, occurred_on: Date.new(2026, 11, 1))

        expect { delete contract_deposit_movement_path(contract, movement) }.not_to change(DepositMovement, :count)
        expect(response).to have_http_status(:not_found)
      end

      it "別の契約の記録は、この契約の URL からは削除できない（404）" do
        other = create(:contract, room: room, moved_in_on: Date.new(2026, 1, 1))
        movement = create(:deposit_movement, contract: other)

        expect { delete contract_deposit_movement_path(contract, movement) }.not_to change(DepositMovement, :count)
        expect(response).to have_http_status(:not_found)
      end
    end

    describe "他のユーザーのデータ" do
      let!(:other_contract) { create(:contract, room: create(:room, number: "999")) }
      let!(:other_movement) { create(:deposit_movement, contract: other_contract) }

      it "他人の契約に追加できない（404）" do
        expect { post contract_deposit_movements_path(other_contract), params: movement_params }
          .not_to change(DepositMovement, :count)
        expect(response).to have_http_status(:not_found)
      end

      it "他人の記録を削除できない（404）" do
        expect { delete contract_deposit_movement_path(other_contract, other_movement) }
          .not_to change(DepositMovement, :count)
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
