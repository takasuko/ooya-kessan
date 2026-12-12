# system spec のブラウザの設定。
# - SELENIUM_DRIVER_URL があるとき（Docker）：selenium コンテナの Chrome をリモートで動かす
# - ないとき（GitHub Actions など）：その環境に入っている Chrome をヘッドレスで動かす
# 失敗したときのスクリーンショットは、Rails が tmp/capybara/ に保存する
require "socket"

# 月次入力の金額欄は label がなく aria-label（例：「101 賃料」）で名前を付けているので、
# fill_in でも aria-label で欄を探せるようにする
Capybara.enable_aria_label = true

SYSTEM_SPEC_SCREEN_SIZE = [ 1400, 1400 ].freeze

RSpec.configure do |config|
  config.before(:each, type: :system) do
    selenium_url = ENV["SELENIUM_DRIVER_URL"]

    if selenium_url.present?
      # ブラウザは別のコンテナにあるので、テスト用のサーバーを
      # 「どこからでも受け付ける（0.0.0.0）」で起動し、web コンテナの IP アドレスで開いてもらう
      Capybara.server_host = "0.0.0.0"
      Capybara.server_port = 4000
      Capybara.app_host = "http://#{IPSocket.getaddress(Socket.gethostname)}:#{Capybara.server_port}"

      driven_by :selenium, using: :headless_chrome, screen_size: SYSTEM_SPEC_SCREEN_SIZE,
                           options: { browser: :remote, url: selenium_url }
    else
      driven_by :selenium, using: :headless_chrome, screen_size: SYSTEM_SPEC_SCREEN_SIZE
    end
  end
end
