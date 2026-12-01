require "rails_helper"

RSpec.describe Employee do
  it "normalizes email to lowercase" do
    employee = create(:employee, email: "  Maria@Example.COM ")

    expect(employee.email).to eq("maria@example.com")
  end

  it "rejects duplicate emails regardless of case" do
    create(:employee, email: "maria@example.com")

    expect(build(:employee, email: "MARIA@example.com")).not_to be_valid
  end

  it "rejects unknown pay types instead of raising" do
    employee = build(:employee, pay_type: "contractor")

    expect(employee).not_to be_valid
    expect(employee.errors[:pay_type]).to be_present
  end

  it "requires a positive whole-cent pay rate" do
    expect(build(:employee, pay_rate_cents: 0)).not_to be_valid
  end

  describe "#ytd_gross_cents" do
    it "sums gross pay from processed pay runs in the given year only" do
      employee = create(:employee, pay_rate_cents: 20_00)
      last_year = create(:pay_run, period_start: Date.new(2025, 12, 1), period_end: Date.new(2025, 12, 14),
                                   pay_date: Date.new(2025, 12, 19))
      this_year = create(:pay_run)
      PayRunProcessor.new(last_year).call
      PayRunProcessor.new(this_year).call

      expect(employee.ytd_gross_cents(2026)).to eq(1_600_00)
    end
  end
end
