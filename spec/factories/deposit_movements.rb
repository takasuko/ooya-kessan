FactoryBot.define do
  factory :deposit_movement do
    contract
    monthly_entry { nil }
    kind { :received }
    amount { 110_000 }
    occurred_on { Date.new(2024, 1, 15) }
    memo { nil }

    trait :refunded do
      kind { :refunded }
    end

    trait :forfeited do
      kind { :forfeited }
    end
  end
end
