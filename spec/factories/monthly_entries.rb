FactoryBot.define do
  factory :monthly_entry do
    contract
    target_month { Date.new(2026, 11, 1) }
    posting_month { target_month }
    rent { 55_000 }
    common_fee { 3_000 }
    parking_fee { 0 }
    key_money { 0 }
    other_income { 0 }
  end
end
