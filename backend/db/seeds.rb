# Demo data for a small coffee shop. Safe to run more than once.

employees = [
  { first_name: "Maria", last_name: "Lopez", email: "maria@sunrisecoffee.test", title: "Store Manager",
    pay_type: "salary", pay_rate_cents: 62_000_00, pto_balance_hours: 64 },
  { first_name: "Devon", last_name: "Carter", email: "devon@sunrisecoffee.test", title: "Shift Lead",
    pay_type: "hourly", pay_rate_cents: 21_50, pto_balance_hours: 32 },
  { first_name: "Aisha", last_name: "Bello", email: "aisha@sunrisecoffee.test", title: "Barista",
    pay_type: "hourly", pay_rate_cents: 17_25, pto_balance_hours: 16 },
  { first_name: "Sam", last_name: "Nguyen", email: "sam@sunrisecoffee.test", title: "Barista",
    pay_type: "hourly", pay_rate_cents: 16_75, pto_balance_hours: 8 }
].map do |attrs|
  Employee.find_or_create_by!(email: attrs[:email]) { |employee| employee.assign_attributes(attrs) }
end

maria, devon, aisha, sam = employees

unless PayRun.exists?(period_start: Date.new(2026, 11, 2), period_end: Date.new(2026, 11, 15))
  pay_run = PayRun.create!(period_start: Date.new(2026, 11, 2), period_end: Date.new(2026, 11, 15),
                           pay_date: Date.new(2026, 11, 20))
  PayRunProcessor.new(pay_run, hours_by_employee: {
    devon.id => [44, 41],
    aisha.id => [32, 36],
    sam.id => [20, 24]
  }).call
end

if TimeOffRequest.none?
  aisha.time_off_requests.create!(start_date: Date.new(2026, 12, 22), end_date: Date.new(2026, 12, 23),
                                  hours: 12, reason: "Holiday travel")
  sam.time_off_requests.create!(start_date: Date.new(2026, 12, 8), end_date: Date.new(2026, 12, 8),
                                hours: 6, reason: "Final exam")
  maria.time_off_requests.create!(start_date: Date.new(2026, 12, 29), end_date: Date.new(2026, 12, 31),
                                  hours: 24, reason: "Family visit")
end

puts "Seeded #{Employee.count} employees, #{PayRun.count} pay run(s), #{TimeOffRequest.count} time-off requests."
