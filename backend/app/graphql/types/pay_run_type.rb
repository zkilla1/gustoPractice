module Types
  class PayRunType < Types::BaseObject
    field :id, ID, null: false
    field :period_start, GraphQL::Types::ISO8601Date, null: false
    field :period_end, GraphQL::Types::ISO8601Date, null: false
    field :pay_date, GraphQL::Types::ISO8601Date, null: false
    field :status, String, null: false
    field :total_gross_cents, Integer, null: false
    field :total_net_cents, Integer, null: false
    field :paystubs, ["Types::PaystubType"], null: false
  end
end
