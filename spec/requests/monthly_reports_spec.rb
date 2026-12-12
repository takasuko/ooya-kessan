require "rails_helper"

RSpec.describe "月次入力（⑤）", type: :request do
  let(:user) { create(:user) }

  def rows_params(contract, **values)
    defaults = { rent: "55000", common_fee: "3000", parking_fee: "", key_money: "", other_income: "",
                 deposit: "", posting_month: "2026-11" }
    { contract.id.to_s => defaults.merge(values) }
  end

  def patch_report(rows, month: "2026-11")
    patch monthly_report_path(month: month), params: { monthly_report: { rows: rows } }
  end

  describe "未ログインのとき" do
    it "ログイン画面へ移動する" do
      get monthly_report_path
      expect(response).to redirect_to(new_session_path)
    end
  end

  context "物件がまだないとき" do
    before { sign_in_as(user) }

    it "物件の登録画面へ移動する" do
      get monthly_report_path
      expect(response).to redirect_to(new_property_path)
    end
  end

  context "物件があるとき" do
    let!(:property) { create(:property, user: user) }
    let!(:room) { create(:room, property: property, number: "101") }
    let!(:contract) do
      create(:contract, room: room, tenant_name: "見本 一郎", moved_in_on: Date.new(2024, 1, 15),
                        monthly_rent: 55_000, common_fee: 3_000)
    end

    before { sign_in_as(user) }

    describe "表示" do
      it "月を指定しないと、前の月を開く" do
        travel_to Date.new(2026, 12, 13) do
          get monthly_report_path
        end
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("月次入力：2026年11月分")
      end

      it "形が正しくない月を指定すると、前の月を開く" do
        travel_to Date.new(2026, 12, 13) do
          get monthly_report_path(month: "2026-99")
        end
        expect(response.body).to include("月次入力：2026年11月分")
      end

      it "その月の契約が並び、未登録なら契約の月額が初期値になる" do
        get monthly_report_path(month: "2026-11")
        expect(response.body).to include("見本 一郎")
        expect(response.body).to include("未登録：前月の内容を初期値として表示しています")
        expect(response.body).to include(%(name="monthly_report[rows][#{contract.id}][rent]"))
        expect(response.body).to include(%(value="55000"))
        expect(response.body).to include(%(value="2026-11"))
      end

      it "その月に入居していた人がいなければ、案内を出す" do
        get monthly_report_path(month: "2023-12")
        expect(response.body).to include("2023年12月に入居していた入居者はいません")
      end

      it "登録済みの月はチップに ✓ が付き、状態が「登録済み」になる" do
        create(:monthly_entry, contract: contract, target_month: Date.new(2026, 11, 1))
        get monthly_report_path(month: "2026-11")
        expect(response.body).to include("登録済み：保存した内容を表示しています")
        expect(response.body).to include("11月 ✓")
        expect(response.body).not_to include("10月 ✓")
      end
    end

    describe "保存" do
      it "保存すると、同じ月の画面に戻り、保存した値が表示される" do
        expect { patch_report(rows_params(contract, rent: "57000", deposit: "110000")) }
          .to change(MonthlyEntry, :count).by(1).and change(DepositMovement, :count).by(1)
        expect(response).to redirect_to(monthly_report_path(month: "2026-11"))

        follow_redirect!
        expect(response.body).to include("2026年11月分を保存しました。")
        expect(response.body).to include(%(value="57000"))
        expect(response.body).to include(%(value="110000"))
      end

      it "同じ月をもう一度保存すると、上書きする" do
        patch_report(rows_params(contract, rent: "57000", deposit: "110000"))
        expect { patch_report(rows_params(contract, rent: "58000", deposit: "100000")) }
          .to not_change(MonthlyEntry, :count).and not_change(DepositMovement, :count)
        expect(contract.monthly_entries.sole.rent).to eq 58_000
        expect(contract.deposit_movements.sole.amount).to eq 100_000
      end

      it "不正な値があると保存せず、エラーと入力した値を表示する" do
        expect { patch_report(rows_params(contract, rent: "-1", common_fee: "4000")) }
          .not_to change(MonthlyEntry, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("101 見本 一郎：賃料は0以上の値にしてください")
        expect(response.body).to include(%(value="4000"))
      end

      it "rows がないと 400" do
        patch monthly_report_path(month: "2026-11"), params: {}
        expect(response).to have_http_status(:bad_request)
      end
    end
  end

  describe "他のユーザーのデータ" do
    let!(:property) { create(:property, user: user) }
    let!(:room) { create(:room, property: property, number: "101") }
    let!(:contract) { create(:contract, room: room, moved_in_on: Date.new(2024, 1, 15)) }
    let!(:other_contract) do
      create(:contract, room: create(:room, number: "999"), tenant_name: "他人 次郎", moved_in_on: Date.new(2024, 1, 15))
    end

    before { sign_in_as(user) }

    it "他人の契約は表示されない" do
      get monthly_report_path(month: "2026-11")
      expect(response.body).not_to include("他人 次郎")
    end

    it "他人の月次入力があっても、自分の月は「未登録」のまま" do
      create(:monthly_entry, contract: other_contract, target_month: Date.new(2026, 11, 1))
      get monthly_report_path(month: "2026-11")
      expect(response.body).to include("未登録：前月の内容を初期値として表示しています")
      expect(response.body).not_to include("11月 ✓")
    end

    it "他人の契約の id を送っても、他人の月次入力・敷金は作られない・変わらない" do
      other_entry = create(:monthly_entry, contract: other_contract, target_month: Date.new(2026, 11, 1), rent: 40_000)
      rows = rows_params(contract).merge(rows_params(other_contract, rent: "1", deposit: "999"))

      expect { patch_report(rows) }.to change(MonthlyEntry, :count).by(1)
      expect(other_entry.reload.rent).to eq 40_000
      expect(other_contract.deposit_movements).to be_empty
    end
  end
end
