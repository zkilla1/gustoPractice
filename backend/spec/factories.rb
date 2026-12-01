FactoryBot.define do
  factory :employee do
    first_name { "Devon" }
    last_name { "Carter" }
    sequence(:email) { |n| "employee#{n}@example.com" }
    title { "Barista" }
    pay_type { "hourly" }
    pay_rate_cents { 25_00 }
    pto_balance_hours { 40 }

    trait :salaried do
      pay_type { "salary" }
      pay_rate_cents { 104_000_00 }
    end

    trait :inactive do
      active { false }
    end
  end

  factory :pay_run do
    period_start { Date.new(2026, 11, 16) }
    period_end { Date.new(2026, 11, 29) }
    pay_date { Date.new(2026, 12, 4) }
  end

  factory :time_off_request do
    employee
    start_date { Date.new(2026, 12, 22) }
    end_date { Date.new(2026, 12, 23) }
    hours { 16 }
    reason { "Vacation" }
  end
end
