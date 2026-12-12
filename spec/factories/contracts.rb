FactoryBot.define do
  factory :contract do
    room
    # 架空の入居者名・住所
    sequence(:tenant_name) { |n| "見本 太郎#{n}" }
    tenant_address { nil }
    starts_on { Date.new(2024, 1, 1) }
    ends_on { Date.new(2025, 12, 31) }
    moved_in_on { Date.new(2024, 1, 15) }
    moved_out_on { nil }
    monthly_rent { 55_000 }
    common_fee { 3_000 }

    trait :moved_out do
      moved_out_on { Date.new(2025, 6, 30) }
    end
  end
end
