module Api
  class PayRunsController < ApplicationController
    rescue_from PayRunProcessor::AlreadyProcessedError do |error|
      render json: { errors: [error.message] }, status: :conflict
    end

    def index
      pay_runs = PayRun.order(pay_date: :desc)
      render json: pay_runs.map { |pay_run| PayRunSerializer.call(pay_run) }
    end

    def show
      pay_run = PayRun.includes(paystubs: :employee).find(params[:id])
      render json: PayRunSerializer.call(pay_run, include_paystubs: true)
    end

    # Creates the pay run and processes it in one step. If processing fails,
    # the whole thing rolls back, so no half-finished pay run is left behind.
    def create
      pay_run = PayRun.transaction do
        run = PayRun.create!(pay_run_params)
        PayRunProcessor.new(run, hours_by_employee: hours_by_employee).call
      end

      render json: PayRunSerializer.call(pay_run.reload, include_paystubs: true), status: :created
    rescue ArgumentError => e
      render json: { errors: [e.message] }, status: :bad_request
    end

    private

    def pay_run_params
      params.require(:pay_run).permit(:period_start, :period_end, :pay_date)
    end

    # Expects { "hours": { "<employee_id>": [week_1_hours, week_2_hours] } }
    def hours_by_employee
      raw = params[:hours]
      return {} if raw.blank?

      raw = raw.respond_to?(:to_unsafe_h) ? raw.to_unsafe_h : raw.to_h
      raw.to_h do |employee_id, weekly_hours|
        [Integer(employee_id), Array(weekly_hours).map { |hours| Float(hours) }]
      end
    end
  end
end
