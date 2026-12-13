class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  # テーブルは 1 対多。MVP では 1 ユーザー 1 物件として、画面では最初の 1 件だけを使う
  has_many :properties, dependent: :destroy

  # 前後の空白を除き、小文字にそろえてから保存・検索する
  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :email_address, presence: true,
                            uniqueness: true,
                            format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
  # 必須チェックと確認用との一致は has_secure_password が行う
  validates :password, length: { minimum: 8 }, allow_nil: true
  # has_secure_password は、確認用が送られてこない（nil）と一致のチェックをしないので、
  # パスワードを決めるときは確認用も必須にする
  validates :password_confirmation, presence: true, if: -> { password.present? }
end
