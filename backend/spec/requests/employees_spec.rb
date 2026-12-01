require "rails_helper"

RSpec.describe "Employees API" do
  describe "POST /api/employees" do
    it "creates an employee" do
      post "/api/employees", params: {
        employee: { first_name: "Aisha", last_name: "Bello", email: "aisha@example.com",
                    pay_type: "hourly", pay_rate_cents: 17_25 }
      }, as: :json

      expect(response).to have_http_status(:created)
      expect(response.parsed_body).to include("full_name" => "Aisha Bello", "pay_type" => "hourly")
    end

    it "returns validation errors" do
      post "/api/employees", params: { employee: { first_name: "", pay_type: "contractor" } }, as: :json

      expect(response).to have_http_status(422)
      expect(response.parsed_body["errors"]).to include("First name can't be blank")
    end
  end

  describe "PATCH /api/employees/:id" do
    it "gives an employee a raise" do
      employee = create(:employee, pay_rate_cents: 20_00)

      patch "/api/employees/#{employee.id}", params: { employee: { pay_rate_cents: 22_00 } }, as: :json

      expect(response).to have_http_status(:ok)
      expect(employee.reload.pay_rate_cents).to eq(22_00)
    end
  end
end
