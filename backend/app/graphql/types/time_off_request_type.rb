module Types
  class TimeOffRequestType < Types::BaseObject
    field :id, ID, null: false
    field :employee, "Types::EmployeeType", null: false
    field :start_date, GraphQL::Types::ISO8601Date, null: false
    field :end_date, GraphQL::Types::ISO8601Date, null: false
    field :hours, Float, null: false
    field :status, String, null: false
    field :reason, String
    field :reviewed_at, GraphQL::Types::ISO8601DateTime
  end
end
