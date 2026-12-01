module Types
  class EmployeeType < Types::BaseObject
    field :id, ID, null: false
    field :first_name, String, null: false
    field :last_name, String, null: false
    field :full_name, String, null: false
    field :email, String, null: false
    field :title, String
    field :pay_type, String, null: false
    field :pay_rate_cents, Integer, null: false,
          description: "Hourly rate for hourly employees, annual salary for salaried employees"
    field :pto_balance_hours, Float, null: false
    field :active, Boolean, null: false
    field :time_off_requests, ["Types::TimeOffRequestType"], null: false
    field :paystubs, ["Types::PaystubType"], null: false
  end
end
