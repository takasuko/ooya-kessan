require "rails_helper"

# シナリオ 5：ログインしていないと、ログイン後の画面は開けない
RSpec.describe "ログインが必要な画面", type: :system do
  {
    "収入の内訳" => :income_breakdown_path,
    "月次入力" => :monthly_report_path,
    "入居者一覧" => :contracts_path,
    "物件・部屋" => :property_path
  }.each do |name, path_helper|
    it "ログインしていないと#{name}は開けず、ログイン画面に移る" do
      visit public_send(path_helper)

      expect(page).to have_current_path(new_session_path)
      expect(page).to have_css("h1", text: "ログイン")
    end
  end

  it "ログインすると、開こうとした画面に戻る" do
    user = create(:user)
    create(:property, user: user)

    visit contracts_path
    expect(page).to have_current_path(new_session_path)

    fill_in "メールアドレス", with: user.email_address
    fill_in "パスワード", with: "password123"
    click_button "ログインする"

    expect(page).to have_current_path(contracts_path)
  end
end
