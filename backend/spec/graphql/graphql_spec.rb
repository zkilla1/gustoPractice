require "rails_helper"

RSpec.describe "GraphQL API", type: :request do
  def graphql(query, variables = {})
    post "/graphql", params: { query: query, variables: variables }, as: :json
    response.parsed_body
  end

  describe "employees query" do
    it "returns active employees with their PTO balance" do
      create(:employee, first_name: "Aisha", last_name: "Bello", pto_balance_hours: 16)
      create(:employee, :inactive, first_name: "Former")

      result = graphql("{ employees { fullName ptoBalanceHours payType } }")

      expect(result["errors"]).to be_nil
      expect(result.dig("data", "employees")).to eq([
        { "fullName" => "Aisha Bello", "ptoBalanceHours" => 16.0, "payType" => "hourly" }
      ])
    end
  end

  describe "approveTimeOff mutation" do
    let(:mutation) do
      <<~GRAPHQL
        mutation($id: ID!) {
          approveTimeOff(id: $id) {
            timeOffRequest { status employee { ptoBalanceHours } }
            errors
          }
        }
      GRAPHQL
    end

    it "approves the request and returns the new balance" do
      request = create(:time_off_request, employee: create(:employee, pto_balance_hours: 40), hours: 8)

      result = graphql(mutation, { id: request.id.to_s })

      payload = result.dig("data", "approveTimeOff")
      expect(payload["errors"]).to eq([])
      expect(payload["timeOffRequest"]).to eq("status" => "approved", "employee" => { "ptoBalanceHours" => 32.0 })
    end

    it "returns a user-facing error when the balance is too low" do
      request = create(:time_off_request, employee: create(:employee, pto_balance_hours: 4), hours: 8)

      result = graphql(mutation, { id: request.id.to_s })

      payload = result.dig("data", "approveTimeOff")
      expect(payload["errors"].first).to match(/PTO balance/)
      expect(payload.dig("timeOffRequest", "status")).to eq("pending")
    end

    it "returns a GraphQL error for an unknown id" do
      result = graphql(mutation, { id: "999" })

      expect(result["errors"].first["message"]).to eq("TimeOffRequest not found")
    end
  end

  describe "requestTimeOff mutation" do
    it "returns validation errors instead of raising" do
      employee = create(:employee)
      result = graphql(<<~GRAPHQL, { employeeId: employee.id.to_s })
        mutation($employeeId: ID!) {
          requestTimeOff(employeeId: $employeeId, startDate: "2026-12-10", endDate: "2026-12-09", hours: 8) {
            timeOffRequest { id }
            errors
          }
        }
      GRAPHQL

      expect(result.dig("data", "requestTimeOff", "errors")).to include("End date can't be before the start date")
    end
  end
end
