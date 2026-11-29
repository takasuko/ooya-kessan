#!/usr/bin/env bash
# Render の Build Command で実行するスクリプト。
# 無料プランには pre-deploy コマンドがないので、マイグレーションもここで行う。

# どれかのコマンドが失敗したら、そこで止める（失敗したままデプロイしない）
set -o errexit

bundle install
bin/rails assets:precompile
bin/rails assets:clean
bin/rails db:migrate
