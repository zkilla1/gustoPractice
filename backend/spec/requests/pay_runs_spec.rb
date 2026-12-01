require "rails_helper"

RSpec.describe "Pay runs API" do
  let(:period) { { period_start: "2026-11-16", period_end: "2026-11-29", pay_date: "2026-12-04" } }

  describe "POST /api/pay_runs" do
    it "creates and processes a pay run with submitted hours" do
      employee = create(:employee, pay_rate_cents: 20_00)

      post "/api/pay_runs", params: { pay_run: period, hours: { employee.id => [45, 40] } }, as: :json

      expect(response).to have_http_status(:created)
      body = response.parsed_body
      expect(body["status"]).to eq("processed")
      expect(body["paystubs"].first).to include(
        "employee_name" => employee.full_name,
        "overtime_hours" => 5.0,
        "gross_cents" => (80 * 20_00) + (5 * 30_00)
      )
    end

    it "returns 422 when the period has already been run" do
      create(:employee)
      post "/api/pay_runs", params: { pay_run: period }, as: :json

      post "/api/pay_runs", params: { pay_run: period }, as: :json

      expect(response).to have_http_status(422)
      expect(response.parsed_body["errors"]).to include(/already has a pay run/)
    end

    it "returns 400 and saves nothing when hours are invalid" do
      employee = create(:employee)

      post "/api/pay_runs", params: { pay_run: period, hours: { employee.id => [-3, 40] } }, as: :json

      expect(response).to have_http_status(:bad_request)
      expect(PayRun.count).to eq(0)
    end
  end

  describe "GET /api/pay_runs/:id" do
    it "returns 404 for a missing pay run" do
      get "/api/pay_runs/999"

      expect(response).to have_http_status(:not_found)
    end
  end
end
