require "rails_helper"

RSpec.describe PayRunProcessor do
  let(:pay_run) { create(:pay_run) }

  it "creates a paystub for every active employee and marks the run processed" do
    hourly = create(:employee, pay_rate_cents: 20_00)
    salaried = create(:employee, :salaried)
    create(:employee, :inactive)

    described_class.new(pay_run, hours_by_employee: { hourly.id => [40, 40] }).call

    expect(pay_run.reload).to be_processed
    expect(pay_run.processed_at).to be_present
    expect(pay_run.paystubs.map(&:employee)).to contain_exactly(hourly, salaried)
  end

  it "stores totals that match the sum of the paystubs" do
    create(:employee, pay_rate_cents: 20_00)
    create(:employee, :salaried)

    described_class.new(pay_run).call

    expect(pay_run.total_gross_cents).to eq(1_600_00 + 4_000_00)
    expect(pay_run.total_net_cents).to eq(pay_run.paystubs.sum(:net_cents))
  end

  it "uses the hours submitted for each employee" do
    employee = create(:employee, pay_rate_cents: 20_00)

    # String keys, like JSON params, should work too.
    described_class.new(pay_run, hours_by_employee: { employee.id.to_s => [42, 40] }).call

    paystub = pay_run.paystubs.find_by!(employee: employee)
    expect(paystub.overtime_hours).to eq(2)
    expect(paystub.gross_cents).to eq((80 * 20_00) + (2 * 30_00))
  end

  it "refuses to process the same pay run twice" do
    create(:employee)
    described_class.new(pay_run).call

    expect { described_class.new(pay_run).call }
      .to raise_error(described_class::AlreadyProcessedError)
    expect(pay_run.paystubs.count).to eq(1)
  end

  it "rolls back every paystub if one employee fails" do
    create(:employee)
    bad = create(:employee)

    expect { described_class.new(pay_run, hours_by_employee: { bad.id => [-5, 40] }).call }
      .to raise_error(ArgumentError)
    expect(Paystub.count).to eq(0)
    expect(pay_run.reload).to be_draft
  end

  it "counts earlier pay runs this year toward the Social Security wage base" do
    executive = create(:employee, :salaried, pay_rate_cents: 5_000_000_00) # $5M salary
    earlier = create(:pay_run, period_start: Date.new(2026, 11, 2), period_end: Date.new(2026, 11, 15),
                               pay_date: Date.new(2026, 11, 20))
    described_class.new(earlier).call # pays ~$192k, past the $184.5k cap

    described_class.new(pay_run).call

    expect(pay_run.paystubs.find_by!(employee: executive).social_security_cents).to eq(0)
  end
end
