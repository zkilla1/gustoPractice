module Mutations
  class BaseMutation < GraphQL::Schema::Mutation
    # Every mutation returns the affected request plus a list of user-facing
    # errors, so clients can show validation problems without parsing exceptions.
    field :time_off_request, Types::TimeOffRequestType
    field :errors, [String], null: false

    private

    def success(time_off_request)
      { time_off_request: time_off_request, errors: [] }
    end

    def failure(messages, time_off_request = nil)
      { time_off_request: time_off_request, errors: Array(messages) }
    end
  end
end
