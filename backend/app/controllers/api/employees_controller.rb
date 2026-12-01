module Api
  class EmployeesController < ApplicationController
    def index
      employees = Employee.order(:last_name, :first_name)
      employees = employees.active if params[:active] == "true"

      render json: employees.map { |employee| EmployeeSerializer.call(employee) }
    end

    def show
      render json: EmployeeSerializer.call(Employee.find(params[:id]))
    end

    def create
      employee = Employee.create!(employee_params)
      render json: EmployeeSerializer.call(employee), status: :created
    end

    def update
      employee = Employee.find(params[:id])
      employee.update!(employee_params)
      render json: EmployeeSerializer.call(employee)
    end

    private

    def employee_params
      params.require(:employee).permit(
        :first_name, :last_name, :email, :title, :pay_type, :pay_rate_cents, :pto_balance_hours, :active
      )
    end
  end
end
