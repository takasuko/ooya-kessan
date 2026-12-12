require "rails_helper"

RSpec.describe "④ 収入の内訳", type: :request do
  let(:user) { create(:user) }

  describe "未ログインのとき" do
    it "ログイン画面へ移動する" do
      get income_breakdown_path
      expect(response).to redirect_to(new_session_path)
    end
  end

  context "物件がまだないとき" do
    before { sign_in_as(user) }

    it "物件の登録へ案内する" do
      get income_breakdown_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("まず、物件と部屋を登録してください。")
      expect(response.body).to include(new_property_path)
    end
  end

  context "物件があるとき" do
    let!(:property) { create(:property, user: user, category: :apartment, address: "東京都架空区見本町1-2-3") }
    let!(:room) { create(:room, property: property, number: "101", area: 20.28, usage: :residential) }

    before { sign_in_as(user) }

    it "入居者がまだいなければ、入居者の登録へ案内する" do
      get income_breakdown_path
      expect(response.body).to include("入居者（賃貸契約）がまだ登録されていません。")
      expect(response.body).to include(new_contract_path)
    end

    context "入居者がいるとき" do
      let!(:contract) do
        create(:contract, room: room, tenant_name: "見本 花子", tenant_address: nil,
                          starts_on: Date.new(2024, 3, 1), ends_on: Date.new(2026, 2, 28),
                          moved_in_on: Date.new(2024, 3, 1), monthly_rent: 55_000, common_fee: 3_000)
      end

      it "その年の月次入力がなければ、月次入力へ案内する" do
        get income_breakdown_path(year: 2025)
        expect(response.body).to include("2025年に計上した月次入力がありません。")
        expect(response.body).to include(monthly_report_path)
      end

      context "月次入力があるとき" do
        before do
          (1..11).each do |month|
            create(:monthly_entry, contract: contract, target_month: Date.new(2025, month, 1),
                                   rent: 55_000, common_fee: 3_000, parking_fee: 5_000)
          end
          create(:deposit_movement, contract: contract, amount: 110_000, occurred_on: Date.new(2024, 3, 1))
        end

        it "決算書と同じ列の並びで、契約ごとの行と合計を表示する" do
          get income_breakdown_path(year: 2025)
          body = response.body

          expect(body).to include("不動産所得の収入の内訳（令和7年分）")
          expect(body).to include("アパート", "住宅用", "東京都架空区見本町1-2-3 101", "見本 花子", "20.28")
          expect(body).to include("自R6.3 至R8.2")
          expect(body).to include("693,000")   # 年額：63,000 × 11 か月
          expect(body).to include("63,000")    # 月額：契約の 賃料 + 共益費 + 最後の月次入力の駐車料
          expect(body).to include("110,000")   # 期末残高
          expect(body).to include(%(id="income_breakdown_total"))
        end

        it "賃貸料は 月額 → 年額 の順に並ぶ" do
          get income_breakdown_path(year: 2025)
          # 上の合計カードにも「賃貸料（年額）の合計」があるので、表の中だけで比べる
          table = response.body[response.body.index(%(id="income_breakdown_table"))..]
          expect(table.index("賃貸料（月額）")).to be < table.index("賃貸料（年額）")
        end

        it "契約期間の「至」が空なら「自」だけを表示する" do
          contract.update!(ends_on: nil)

          get income_breakdown_path(year: 2025)
          expect(response.body).to include("自R6.3")
          expect(response.body).not_to include("至R")
        end

        it "未登録の月を、月次入力へのリンクで案内する" do
          travel_to Date.new(2026, 2, 10) do
            sign_in_as(user)
            get income_breakdown_path(year: 2025)
          end
          expect(response.body).to include(%(id="unregistered_months"))
          expect(response.body).to include(monthly_report_path(month: "2025-12"))
        end

        it "年をまたぐ月（12 月分と翌年 1 月分）の確認を表示する" do
          get income_breakdown_path(year: 2025)
          expect(response.body).to include("年をまたぐ月を確認")
          expect(response.body).to include(monthly_report_path(month: "2026-01"))
        end
      end
    end

    describe "対象年" do
      it "年を指定しなければ、1〜3 月は前の年を表示する" do
        travel_to Date.new(2026, 3, 10) do
          sign_in_as(user)
          get income_breakdown_path
        end
        expect(response.body).to include("令和7年分")
      end

      it "年を指定しなければ、4 月以降は今年を表示する" do
        travel_to Date.new(2026, 4, 1) do
          sign_in_as(user)
          get income_breakdown_path
        end
        expect(response.body).to include("令和8年分")
      end

      it "形が正しくない年なら、初期値の年を表示する" do
        travel_to Date.new(2026, 12, 13) do
          sign_in_as(user)
          get income_breakdown_path(year: "abc")
        end
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("令和8年分")
      end
    end

    it "他のユーザーの入居者は表示しない" do
      other_contract = create(:contract, tenant_name: "他人 太郎")
      create(:monthly_entry, contract: other_contract, target_month: Date.new(2025, 1, 1))

      get income_breakdown_path(year: 2025)
      expect(response.body).not_to include("他人 太郎")
    end
  end
end
