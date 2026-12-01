module Types
  class QueryType < Types::BaseObject
    field :employees, [Types::EmployeeType], null: false do
      argument :active_only, Boolean, required: false, default_value: true
    end

    field :employee, Types::EmployeeType do
      argument :id, ID, required: true
    end

    field :pay_runs, [Types::PayRunType], null: false do
      argument :limit, Integer, required: false, default_value: 10
    end

    field :time_off_requests, [Types::TimeOffRequestType], null: false do
      argument :status, String, required: false
    end

    def employees(active_only:)
      scope = Employee.order(:last_name, :first_name)
      active_only ? scope.active : scope
    end

    def employee(id:)
      Employee.find_by(id: id)
    end

    def pay_runs(limit:)
      PayRun.order(pay_date: :desc).limit(limit.clamp(1, 50))
    end

    def time_off_requests(status: nil)
      scope = TimeOffRequest.includes(:employee).order(:start_date)
      status.present? ? scope.where(status: status) : scope
    end
  end
end
