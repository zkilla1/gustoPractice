require "rails_helper"

RSpec.describe PayrollCalculator do
  def calculate(**options)
    described_class.new(**options).call
  end

  describe "salaried employees" do
    it "pays 1/26 of the annual salary each biweekly period" do
      result = calculate(pay_type: "salary", pay_rate_cents: 104_000_00)

      expect(result.gross_cents).to eq(4_000_00)
    end

    it "withholds Social Security (6.2%), Medicare (1.45%) and federal tax (12%)" do
      result = calculate(pay_type: "salary", pay_rate_cents: 104_000_00)

      expect(result.social_security_cents).to eq(248_00)
      expect(result.medicare_cents).to eq(58_00)
      expect(result.federal_withholding_cents).to eq(480_00)
      expect(result.net_cents).to eq(3_214_00)
      expect(result.total_taxes_cents).to eq(786_00)
    end

    it "never pays overtime, because salaried employees are exempt" do
      result = calculate(pay_type: "salary", pay_rate_cents: 104_000_00, weekly_hours: [55, 50])

      expect(result.overtime_hours).to eq(0)
      expect(result.gross_cents).to eq(4_000_00)
    end
  end

  describe "hourly employees" do
    it "pays rate x hours with no overtime at 40 hours a week" do
      result = calculate(pay_type: "hourly", pay_rate_cents: 25_00, weekly_hours: [40, 40])

      expect(result.regular_hours).to eq(80)
      expect(result.overtime_hours).to eq(0)
      expect(result.gross_cents).to eq(2_000_00)
    end

    it "calculates overtime per workweek, not per pay period" do
      # 83 total hours, but overtime is 5 (week 1), not 3 (83 - 80).
      result = calculate(pay_type: "hourly", pay_rate_cents: 25_00, weekly_hours: [45, 38])

      expect(result.regular_hours).to eq(78)
      expect(result.overtime_hours).to eq(5)
      expect(result.gross_cents).to eq((78 * 25_00) + (5 * 37_50))
    end

    it "handles fractional hours without floating-point drift" do
      result = calculate(pay_type: "hourly", pay_rate_cents: 20_00, weekly_hours: [37.3, 0])

      expect(result.gross_cents).to eq(746_00)
    end

    it "rounds half a cent up" do
      # $17.33 x 37.5 = $649.875
      result = calculate(pay_type: "hourly", pay_rate_cents: 17_33, weekly_hours: [37.5, 0])

      expect(result.gross_cents).to eq(649_88)
    end
  end

  describe "Social Security wage base" do
    it "only taxes wages up to the annual wage base" do
      # $500 of this $4,000 check is still under the $184,500 cap.
      result = calculate(pay_type: "salary", pay_rate_cents: 104_000_00, ytd_gross_cents: 184_000_00)

      expect(result.social_security_cents).to eq(31_00)
    end

    it "stops Social Security entirely once the cap is reached" do
      result = calculate(pay_type: "salary", pay_rate_cents: 104_000_00, ytd_gross_cents: 190_000_00)

      expect(result.social_security_cents).to eq(0)
      expect(result.medicare_cents).to eq(58_00) # Medicare has no cap
    end
  end

  describe "input validation" do
    it "rejects unknown pay types" do
      expect { calculate(pay_type: "contractor", pay_rate_cents: 1) }.to raise_error(ArgumentError)
    end

    it "rejects negative hours" do
      expect { calculate(pay_type: "hourly", pay_rate_cents: 25_00, weekly_hours: [-1, 40]) }
        .to raise_error(ArgumentError, /negative/)
    end

    it "rejects a zero pay rate" do
      expect { calculate(pay_type: "hourly", pay_rate_cents: 0) }.to raise_error(ArgumentError)
    end
  end
end
