# CLAUDE.md

## 回答のルール
- 必ず日本語で回答する。
- 作業者は RUNTEQ 受講生。コマンドを案内するときは、1行ずつ、実行する場所と各部分の意味を添える。
- エラーが出たら、どの行を読めば原因がわかるかを説明する。
- 大きな変更の前に、変更するファイルと方針を先に示す。
- コマンドを実行する前に、チャットに「実行するコマンド」「何をするか」「各部分の意味」を日本語で書いてから実行する。

## アプリ概要
- 名前：大家さんの決算メーカー（仮）
- 管理会社の月次収支報告書の数字を手入力で登録すると、青色申告決算書の「不動産所得の収入の内訳」をそのまま転記できる一覧を作る。
- MVP は「収入の内訳」のみ。経費・損益計算書・PDF の LLM 読み取りは MVP 後。

## 開発環境
- WSL2 (Ubuntu) + Docker Desktop。
- rails / bundle / rspec / rubocop などは、必ず `docker compose exec web ...` で実行する。WSL に直接 Ruby を入れない。
- 技術：Ruby 3.4 / Rails 8.1（Hotwire）/ PostgreSQL / Rails 8 標準の認証ジェネレーター / Tailwind CSS / RSpec・FactoryBot・Capybara / RuboCop / GitHub Actions
- 本番：Render（Web, Free）+ Neon（PostgreSQL, Free）

## Git のルール
- main に直接コミットしない。issue ごとに `feature/<issue番号>-<内容>` ブランチを切る。
- PR 本文に `Closes #<issue番号>` を書く。
- PR のマージはユーザーが行う。
- `config/master.key`、`.env`、実際の金額・実在の入居者名はコミットしない。サンプルデータは架空の名前を使う。

## テーブル設計（すべて 1 対多）
- users：email_address, password_digest
- sessions：user_id, ip_address, user_agent
- properties：user_id, name, category(enum), address
- rooms：property_id, number, area(decimal), usage(enum)
- contracts：room_id, tenant_name, tenant_address, starts_on, ends_on, moved_in_on, moved_out_on, monthly_rent, common_fee
- monthly_entries：contract_id, target_month, posting_month, rent, common_fee, parking_fee, key_money, other_income（contract_id + target_month でユニーク）
- deposit_movements：contract_id, kind(enum: 受領/返還/償却), amount, occurred_on, memo

## 集計のルール
- 月次入力は「部屋ごと」ではなく「契約ごと」。同じ月に入居者が入れ替わると 2 行になる。
- 収入は posting_month（計上月）で集計する。初期値は報告書の対象月で、年をまたぐ場合はユーザーが修正する。
- 月次入力の敷金は deposit_movements に「受領」として保存する。
- 年末の敷金残高 = 12/31 までの 受領 − 返還 − 償却。償却は「名義書換料その他」に含める。
