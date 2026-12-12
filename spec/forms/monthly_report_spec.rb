require "rails_helper"

RSpec.describe MonthlyReport do
  let(:property) { create(:property) }
  let(:room101) { create(:room, property: property, number: "101") }
  let(:room102) { create(:room, property: property, number: "102") }
  let(:month) { Date.new(2026, 11, 1) }
  let!(:contract) do
    create(:contract, room: room101, moved_in_on: Date.new(2024, 1, 15), monthly_rent: 55_000, common_fee: 3_000)
  end

  def report_for(target_month = month)
    described_class.new(property: property, month: target_month)
  end

  # 画面から送られてくる形（{ "契約の id" => { "rent" => "55000", ... } }）
  def row_params(contract, **values)
    defaults = { rent: "55000", common_fee: "3000", parking_fee: "", key_money: "", other_income: "",
                 deposit: "", posting_month: "2026-11" }
    { contract.id.to_s => defaults.merge(values).transform_keys(&:to_s) }
  end

  def save_report(params, target_month = month)
    report = report_for(target_month)
    report.assign(ActionController::Parameters.new(params).permit!)
    report.save
    report
  end

  describe ".parse_month" do
    it "「2026-11」を 2026/11/1 にする" do
      expect(described_class.parse_month("2026-11")).to eq Date.new(2026, 11, 1)
      expect(described_class.parse_month("2026-1")).to eq Date.new(2026, 1, 1)
    end

    it "形が正しくなければ nil" do
      [ nil, "", "2026-13", "2026/11", "abc", "1999-01" ].each do |value|
        expect(described_class.parse_month(value)).to be_nil
      end
    end
  end

  describe ".default_month" do
    it "前の月" do
      expect(described_class.default_month(Date.new(2026, 12, 13))).to eq Date.new(2026, 11, 1)
      expect(described_class.default_month(Date.new(2027, 1, 5))).to eq Date.new(2026, 12, 1)
    end
  end

  describe "並べる契約" do
    it "その月に入居していた契約を、部屋番号の順に並べる" do
      other = create(:contract, room: room102, moved_in_on: Date.new(2025, 4, 1))
      create(:contract, :moved_out, room: room102) # 2025/6/30 に退去済み
      create(:contract, room: create(:room, number: "999"), moved_in_on: Date.new(2024, 1, 1)) # 他人の物件

      expect(report_for.rows.map(&:contract)).to eq [ contract, other ]
    end

    it "同じ月に入居者が入れ替わると、2 行になる" do
      leaving = create(:contract, room: room102, moved_in_on: Date.new(2024, 1, 1), moved_out_on: Date.new(2026, 11, 10))
      coming = create(:contract, room: room102, moved_in_on: Date.new(2026, 11, 20))

      rows = report_for.rows
      expect(rows.map(&:contract)).to eq [ contract, leaving, coming ]
      expect(rows.last.moved_in_this_month?).to be true
      expect(rows.second.moved_out_this_month?).to be true
    end

    it "入居日を直して対象外になっても、その月のデータがある契約は表示する" do
      create(:monthly_entry, contract: contract, target_month: month)
      contract.update!(moved_in_on: Date.new(2026, 12, 1))

      expect(report_for.rows.map(&:contract)).to eq [ contract ]
    end
  end

  describe "初期値（#23）" do
    it "前月も今月もデータがなければ、契約の月額賃料・共益費を使う" do
      row = report_for.rows.first
      expect(row.field_value(:rent)).to eq 55_000
      expect(row.field_value(:common_fee)).to eq 3_000
      expect(row.field_value(:parking_fee)).to eq 0
      expect(row.posting_month_value).to eq "2026-11"
      expect(report_for).not_to be_registered
    end

    it "前月があれば、前月の賃料・共益費・駐車料を使う" do
      create(:monthly_entry, contract: contract, target_month: Date.new(2026, 10, 1),
                             rent: 60_000, common_fee: 4_000, parking_fee: 8_000)

      row = report_for.rows.first
      expect(row.field_value(:rent)).to eq 60_000
      expect(row.field_value(:common_fee)).to eq 4_000
      expect(row.field_value(:parking_fee)).to eq 8_000
    end

    it "礼金・その他・敷金・計上年月は前月からコピーしない" do
      previous = create(:monthly_entry, contract: contract, target_month: Date.new(2026, 10, 1),
                                        posting_month: Date.new(2026, 9, 1), key_money: 110_000, other_income: 5_000)
      create(:deposit_movement, contract: contract, monthly_entry: previous, amount: 110_000,
                                occurred_on: Date.new(2026, 10, 1))

      row = report_for.rows.first
      expect(row.field_value(:key_money)).to eq 0
      expect(row.field_value(:other_income)).to eq 0
      expect(row.field_value(:deposit)).to eq 0
      expect(row.posting_month_value).to eq "2026-11"
    end

    it "その月のデータがあれば、保存した値（敷金を含む）を表示する" do
      entry = create(:monthly_entry, contract: contract, target_month: month, rent: 50_000,
                                     posting_month: Date.new(2026, 12, 1))
      create(:deposit_movement, contract: contract, monthly_entry: entry, amount: 110_000, occurred_on: month)

      report = report_for
      row = report.rows.first
      expect(row.field_value(:rent)).to eq 50_000
      expect(row.field_value(:deposit)).to eq 110_000
      expect(row.posting_month_value).to eq "2026-12"
      expect(report).to be_registered
    end
  end

  describe "#save" do
    it "全行を保存する。空欄は 0 になる" do
      second = create(:contract, room: room102, moved_in_on: Date.new(2025, 4, 1))
      params = row_params(contract, rent: "55000", parking_fee: "8000")
                 .merge(row_params(second, rent: "60000", common_fee: "", key_money: "120000"))

      expect { save_report(params) }.to change(MonthlyEntry, :count).by(2)

      first_entry = contract.monthly_entries.find_by!(target_month: month)
      expect(first_entry).to have_attributes(rent: 55_000, common_fee: 3_000, parking_fee: 8_000,
                                             key_money: 0, other_income: 0, posting_month: month)
      second_entry = second.monthly_entries.find_by!(target_month: month)
      expect(second_entry).to have_attributes(rent: 60_000, common_fee: 0, key_money: 120_000)
    end

    it "同じ月をもう一度保存すると、上書きする（件数は増えない）" do
      save_report(row_params(contract, rent: "55000"))

      expect { save_report(row_params(contract, rent: "57000")) }.not_to change(MonthlyEntry, :count)
      expect(contract.monthly_entries.find_by!(target_month: month).rent).to eq 57_000
    end

    it "計上年月を変えて保存できる（#24）" do
      save_report(row_params(contract, posting_month: "2027-01"))
      expect(contract.monthly_entries.find_by!(target_month: month).posting_month).to eq Date.new(2027, 1, 1)
    end

    it "全部 0 の行も保存し、その月は登録済みになる" do
      save_report(row_params(contract, rent: "", common_fee: ""))
      expect(contract.monthly_entries.find_by!(target_month: month).rent).to eq 0
      expect(report_for).to be_registered
    end

    it "他のユーザーの契約の id が送られてきても、保存しない" do
      other_contract = create(:contract, room: create(:room, number: "999"))
      params = row_params(contract).merge(row_params(other_contract, rent: "1"))

      expect { save_report(params) }.to change(MonthlyEntry, :count).by(1)
      expect(other_contract.monthly_entries).to be_empty
    end

    describe "不正な値" do
      it "1 行でも不正な値があれば、何も保存せず、その行にエラーが付く" do
        second = create(:contract, room: room102, moved_in_on: Date.new(2025, 4, 1))
        params = row_params(contract, deposit: "110000").merge(row_params(second, rent: "-1"))

        report = nil
        expect { report = save_report(params) }.not_to change(MonthlyEntry, :count)
        expect(DepositMovement.count).to eq 0
        expect(report.rows.first.errors).to be_empty
        expect(report.rows.second.errors.full_messages).to include("賃料は0以上の値にしてください")
      end

      it "小数・上限以上・数字でない値はエラー" do
        params = row_params(contract, rent: "1.5", common_fee: Contract::MAX_AMOUNT.to_s, deposit: "abc")
        report = save_report(params)

        expect(report.rows.first.errors).to include(:rent, :common_fee, :deposit)
        expect(MonthlyEntry.count).to eq 0
      end

      it "計上年月が空・形が正しくないとエラー" do
        report = save_report(row_params(contract, posting_month: ""))
        expect(report.rows.first.errors.full_messages).to include("計上年月を入力してください")
      end

      it "入力した値は、エラーのあとも入力欄に残る" do
        report = save_report(row_params(contract, rent: "-1", deposit: "5000", posting_month: "2027-01"))
        row = report.rows.first
        expect(row.field_value(:rent)).to eq "-1"
        expect(row.field_value(:deposit)).to eq "5000"
        expect(row.posting_month_value).to eq "2027-01"
      end
    end

    describe "敷金（#25）" do
      it "敷金欄の金額を、対象月の 1 日付の「受領」として保存する" do
        save_report(row_params(contract, deposit: "110000"))

        movement = contract.deposit_movements.sole
        entry = contract.monthly_entries.find_by!(target_month: month)
        expect(movement).to have_attributes(kind: "received", amount: 110_000, occurred_on: month,
                                            monthly_entry: entry)
      end

      it "同じ月を保存し直しても、受領は二重にならず、金額が書き換わる" do
        save_report(row_params(contract, deposit: "110000"))

        expect { save_report(row_params(contract, deposit: "100000")) }.not_to change(DepositMovement, :count)
        expect(contract.deposit_movements.sole.amount).to eq 100_000
      end

      it "敷金欄を 0（空欄）にして保存し直すと、その月の受領が消える" do
        save_report(row_params(contract, deposit: "110000"))

        expect { save_report(row_params(contract, deposit: "0")) }.to change(DepositMovement, :count).by(-1)
        expect { save_report(row_params(contract, deposit: "")) }.not_to change(DepositMovement, :count)
      end

      it "手で追加した敷金の動きには触らない" do
        manual = create(:deposit_movement, contract: contract, amount: 55_000, occurred_on: Date.new(2024, 1, 15))
        save_report(row_params(contract, deposit: "110000"))
        save_report(row_params(contract, deposit: "0"))

        expect(contract.deposit_movements.reload).to eq [ manual ]
      end

      it "敷金欄を 0 のまま保存しても、受領は作らない" do
        expect { save_report(row_params(contract, deposit: "0")) }.not_to change(DepositMovement, :count)
      end
    end
  end

  describe "合計" do
    it "列ごとの合計と、敷金を含めた照合用の合計を返す" do
      create(:contract, room: room102, moved_in_on: Date.new(2025, 4, 1), monthly_rent: 60_000, common_fee: 4_000)
      report = report_for
      report.assign(ActionController::Parameters.new(row_params(contract, deposit: "110000")).permit!)

      expect(report.column_total(:rent)).to eq 115_000
      expect(report.column_total(:deposit)).to eq 110_000
      expect(report.total).to eq 115_000 + 7_000 + 110_000
    end
  end

  describe ".registered_months" do
    it "自分の物件で、月次入力がある月だけを返す" do
      create(:monthly_entry, contract: contract, target_month: Date.new(2026, 3, 1))
      create(:monthly_entry, contract: contract, target_month: Date.new(2026, 11, 1))
      create(:monthly_entry, contract: contract, target_month: Date.new(2025, 12, 1)) # 前の年
      create(:monthly_entry, target_month: Date.new(2026, 5, 1)) # 他人の物件

      expect(described_class.registered_months(property, 2026))
        .to contain_exactly(Date.new(2026, 3, 1), Date.new(2026, 11, 1))
    end
  end
end
