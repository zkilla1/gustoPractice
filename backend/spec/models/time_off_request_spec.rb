require "rails_helper"

RSpec.describe TimeOffRequest do
  let(:employee) { create(:employee, pto_balance_hours: 40) }

  describe "validations" do
    it "requires the end date to be on or after the start date" do
      request = build(:time_off_request, start_date: Date.new(2026, 12, 10), end_date: Date.new(2026, 12, 9))

      expect(request).not_to be_valid
      expect(request.errors[:end_date]).to include("can't be before the start date")
    end

    it "requires a positive number of hours" do
      expect(build(:time_off_request, hours: 0)).not_to be_valid
    end

    it "starts out pending" do
      expect(create(:time_off_request)).to be_pending
    end
  end

  describe "#approve!" do
    it "deducts the hours from the employee's PTO balance" do
      request = create(:time_off_request, employee: employee, hours: 16)

      request.approve!

      expect(request).to be_approved
      expect(request.reviewed_at).to be_present
      expect(employee.reload.pto_balance_hours).to eq(24)
    end

    it "does not let an employee go below zero PTO" do
      request = create(:time_off_request, employee: employee, hours: 41)

      expect { request.approve! }.to raise_error(ActiveRecord::RecordInvalid, /PTO balance/)
      expect(request.reload).to be_pending
      expect(employee.reload.pto_balance_hours).to eq(40)
    end

    it "cannot approve the same request twice" do
      request = create(:time_off_request, employee: employee, hours: 8)
      request.approve!

      expect { request.approve! }.to raise_error(described_class::InvalidTransition)
      expect(employee.reload.pto_balance_hours).to eq(32)
    end
  end

  describe "#deny!" do
    it "marks the request denied without touching the balance" do
      request = create(:time_off_request, employee: employee, hours: 8)

      request.deny!

      expect(request).to be_denied
      expect(employee.reload.pto_balance_hours).to eq(40)
    end

    it "cannot deny an approved request" do
      request = create(:time_off_request, employee: employee, hours: 8)
      request.approve!

      expect { request.deny! }.to raise_error(described_class::InvalidTransition)
    end
  end
end
