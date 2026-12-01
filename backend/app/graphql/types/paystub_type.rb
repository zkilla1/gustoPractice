module Types
  class PaystubType < Types::BaseObject
    field :id, ID, null: false
    field :employee, "Types::EmployeeType", null: false
    field :pay_run, "Types::PayRunType", null: false
    field :regular_hours, Float, null: false
    field :overtime_hours, Float, null: false
    field :gross_cents, Integer, null: false
    field :federal_withholding_cents, Integer, null: false
    field :social_security_cents, Integer, null: false
    field :medicare_cents, Integer, null: false
    field :net_cents, Integer, null: false
  end
end
