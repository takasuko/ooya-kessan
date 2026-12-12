FactoryBot.define do
  factory :room do
    property
    sequence(:number) { |n| (100 + n).to_s }
    area { 20.28 }
    usage { :residential }
  end
end
