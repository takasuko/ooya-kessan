FactoryBot.define do
  factory :property do
    user
    # 架空の物件名・住所
    sequence(:name) { |n| "サンプルハイツ#{n}" }
    category { :apartment }
    address { "東京都架空区見本町1-2-3" }
  end
end
