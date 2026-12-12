FactoryBot.define do
  factory :user do
    # 架空のメールアドレス（example.com はテスト用に予約されたドメイン）
    sequence(:email_address) { |n| "user#{n}@example.com" }
    password { "password123" }
    password_confirmation { "password123" }
  end
end
