# bin/rails db:seed で実行する。Render ではデプロイのたびに bin/render-build.sh から実行される。
#
# デモ用アカウント（demo@example.com）と架空データを作り直す。
# パスワードは環境変数 DEMO_USER_PASSWORD から読む。設定されていなければ、デモ用ユーザーは作らない。
require_relative "seeds/demo_data"

DemoData.call(ENV["DEMO_USER_PASSWORD"])
