module Mutations
  class RequestTimeOff < BaseMutation
    description "Create a pending time-off request for an employee"

    argument :employee_id, ID, required: true
    argument :start_date, GraphQL::Types::ISO8601Date, required: true
    argument :end_date, GraphQL::Types::ISO8601Date, required: true
    argument :hours, Float, required: true
    argument :reason, String, required: false

    def resolve(employee_id:, start_date:, end_date:, hours:, reason: nil)
      employee = Employee.find(employee_id)
      request = employee.time_off_requests.build(
        start_date: start_date, end_date: end_date, hours: hours, reason: reason
      )

      request.save ? success(request) : failure(request.errors.full_messages)
    end
  end
end
