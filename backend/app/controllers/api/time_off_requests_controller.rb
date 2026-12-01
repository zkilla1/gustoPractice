module Api
  class TimeOffRequestsController < ApplicationController
    rescue_from TimeOffRequest::InvalidTransition do |error|
      render json: { errors: [error.message] }, status: :conflict
    end

    def index
      requests = TimeOffRequest.includes(:employee).order(:start_date)
      requests = requests.where(status: params[:status]) if params[:status].present?

      render json: requests.map { |request| TimeOffRequestSerializer.call(request) }
    end

    def create
      employee = Employee.find(params.require(:time_off_request)[:employee_id])
      request = employee.time_off_requests.create!(time_off_request_params)

      render json: TimeOffRequestSerializer.call(request), status: :created
    end

    def approve
      request = TimeOffRequest.find(params[:id])
      request.approve!
      render json: TimeOffRequestSerializer.call(request)
    end

    def deny
      request = TimeOffRequest.find(params[:id])
      request.deny!
      render json: TimeOffRequestSerializer.call(request)
    end

    private

    def time_off_request_params
      params.require(:time_off_request).permit(:start_date, :end_date, :hours, :reason)
    end
  end
end
