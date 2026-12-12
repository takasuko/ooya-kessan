# system spec で使う操作をまとめたもの
module SystemHelpers
  # ログイン画面から、メールアドレスとパスワードを入れてログインする
  def sign_in_via_form(user, password: "password123")
    visit new_session_path
    fill_in "メールアドレス", with: user.email_address
    fill_in "パスワード", with: password
    click_button "ログインする"
    expect(page).to have_content "ログインしました。"
  end

  # 月次入力の 1 行（契約ごと）の中だけを操作する。
  # 同じ部屋に 2 人いる月は、aria-label（「201 賃料」）が 2 つになるので、行で区別する
  def within_monthly_row(contract, &block)
    within("##{ActionView::RecordIdentifier.dom_id(contract, :monthly_report)}", &block)
  end

  # 収入の内訳の 1 行（契約ごと）
  def breakdown_row(contract)
    find("##{ActionView::RecordIdentifier.dom_id(contract, :breakdown)}")
  end
end

RSpec.configure do |config|
  config.include SystemHelpers, type: :system
end
