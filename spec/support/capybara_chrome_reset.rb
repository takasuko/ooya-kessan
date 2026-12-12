# Chrome 158 と Capybara 3.40.0 の組み合わせの不具合への一時的な対応。
#
# Capybara はテストのたびに（reset! で）、Storage.clearDataForOrigin に origin: "*"（すべてのサイト）を渡して
# Cookie などを消す。Chrome 158 から "*" が受け付けられなくなり、
# 「invalid argument: * is not a valid URL」でテストの後片付けが失敗する。
#
# ここでは、origin: "*" のときだけ次のように消し方を変える。
# - Cookie：Network.clearBrowserCookies で全部消す
# - Storage：テスト用サーバーのオリジン（http://127.0.0.1:ポート など）を指定して消す
#
# Capybara が直ったら、このファイルを消す。
# https://github.com/teamcapybara/capybara/issues/2865
require "capybara/selenium/driver"
require "capybara/selenium/driver_specializations/chrome_driver"

module CapybaraChromeResetFix
  private

  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
    app_origins.each do |origin|
      super(cmd, params.merge(origin: origin))
    end
  end

  # テスト用サーバーの URL。Docker では Capybara.app_host（web コンテナの IP アドレス）で開いている
  def app_origins
    [ Capybara.app_host, Capybara.current_session.server&.base_url ].compact.uniq
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeResetFix)
