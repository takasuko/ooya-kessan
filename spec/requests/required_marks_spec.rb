require "rails_helper"

# 必須の印（※）と入力欄の required 属性が、どのフォームでも食い違わないことを確認する
RSpec.describe "必須の印", type: :request do
  let(:user) { create(:user) }
  let(:property) { create(:property, user: user) }
  let(:room) { create(:room, property: property, number: "101") }
  let(:contract) { create(:contract, room: room, moved_in_on: Date.new(2025, 4, 1), moved_out_on: nil) }

  def html
    Nokogiri::HTML(response.body)
  end

  # 印は、目に見える※（読み上げない）と、読み上げ用の「必須」の組
  def marked?(node)
    node.at_css("span[aria-hidden='true']")&.text == "※" && node.at_css("span.sr-only")&.text == "必須"
  end

  # ラベルのある欄を調べ、印のある欄と required の欄が、どちらも expected と同じことを確認する
  def expect_required_fields(*expected)
    expect(response).to have_http_status(:ok)
    labels = html.css("label")
    marked = labels.select { |label| marked?(label) }.map { |label| label["for"] }
    required = labels.map { |label| html.at_css("##{label['for']}") }.select { |field| field.key?("required") }.map { |field| field["id"] }

    expect(marked).to match_array(expected)
    expect(required).to match_array(expected)
    expect(html.text).to include("※は必須項目です")
  end

  it "新規登録" do
    get new_registration_path
    expect_required_fields("user_email_address", "user_password", "user_password_confirmation")
  end

  it "ログイン" do
    get new_session_path
    expect_required_fields("email_address", "password")
  end

  context "ログインしているとき" do
    before { sign_in_as(user) }

    it "物件の登録・編集" do
      fields = %w[property_name property_category property_address]
      get new_property_path
      expect_required_fields(*fields)

      property
      get edit_property_path
      expect_required_fields(*fields)
    end

    it "部屋の追加・編集（貸付面積は任意）" do
      property
      get new_property_room_path
      expect_required_fields("room_number", "room_usage")

      get edit_property_room_path(room)
      expect_required_fields("room_number", "room_usage")
    end

    it "入居者の登録・編集と、敷金の動きの追加" do
      contract_fields = %w[contract_room_id contract_tenant_name contract_moved_in_on
                           contract_monthly_rent contract_common_fee]
      room
      get new_contract_path
      expect_required_fields(*contract_fields)

      get contract_path(contract)
      expect_required_fields(*contract_fields, "deposit_movement_occurred_on", "deposit_movement_kind", "deposit_movement_amount")
    end

    it "月次入力は、計上年月の見出しだけに印が付く" do
      contract
      get monthly_report_path(month: "2025-04")

      expect(html.css("th").select { |th| marked?(th) }.map(&:text)).to eq [ "計上年月※必須" ]
      expect(html.css("input[required]").pluck("id")).to eq [ "monthly_report_#{contract.id}_posting_month" ]
      expect(html.text).to include("※は必須項目です")
    end
  end
end
