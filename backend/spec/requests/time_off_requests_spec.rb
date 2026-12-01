require "rails_helper"

RSpec.describe "Time off requests API" do
  let(:employee) { create(:employee, pto_balance_hours: 20) }

  it "creates a pending request" do
    post "/api/time_off_requests", params: {
      time_off_request: { employee_id: employee.id, start_date: "2026-12-22", end_date: "2026-12-22", hours: 8 }
    }, as: :json

    expect(response).to have_http_status(:created)
    expect(response.parsed_body["status"]).to eq("pending")
  end

  it "approves a request and returns 409 if approved again" do
    request = create(:time_off_request, employee: employee, hours: 8)

    post "/api/time_off_requests/#{request.id}/approve"
    expect(response).to have_http_status(:ok)
    expect(employee.reload.pto_balance_hours).to eq(12)

    post "/api/time_off_requests/#{request.id}/approve"
    expect(response).to have_http_status(:conflict)
  end

  it "filters by status" do
    create(:time_off_request, employee: employee, hours: 4)
    create(:time_off_request, employee: employee, hours: 4).deny!

    get "/api/time_off_requests", params: { status: "pending" }

    expect(response.parsed_body.size).to eq(1)
  end
end
