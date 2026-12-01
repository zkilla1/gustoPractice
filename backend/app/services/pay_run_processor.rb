# Runs payroll for every active employee in a pay period: calculates each
# paycheck, saves the paystubs and marks the pay run as processed.
#
# Everything happens in one database transaction, so a failure halfway through
# never leaves a pay run with only some employees paid.
class PayRunProcessor
  class AlreadyProcessedError < StandardError; end

  # hours_by_employee: { employee_id => [week_1_hours, week_2_hours] }
  # Hourly employees without an entry are assumed to have worked 40/week.
  def initialize(pay_run, hours_by_employee: {})
    @pay_run = pay_run
    @hours_by_employee = hours_by_employee.transform_keys(&:to_i)
  end

  def call
    PayRun.transaction do
      # Lock the row so the same pay run can't be processed twice concurrently.
      pay_run.lock!
      raise AlreadyProcessedError, "Pay run #{pay_run.id} has already been processed" if pay_run.processed?

      Employee.active.find_each { |employee| create_paystub_for(employee) }

      pay_run.update!(
        status: "processed",
        processed_at: Time.current,
        total_gross_cents: pay_run.paystubs.sum(:gross_cents),
        total_net_cents: pay_run.paystubs.sum(:net_cents)
      )
    end

    pay_run
  end

  private

  attr_reader :pay_run, :hours_by_employee

  def create_paystub_for(employee)
    result = PayrollCalculator.new(
      pay_type: employee.pay_type,
      pay_rate_cents: employee.pay_rate_cents,
      weekly_hours: hours_by_employee.fetch(employee.id, PayrollCalculator::DEFAULT_WEEKLY_HOURS),
      ytd_gross_cents: employee.ytd_gross_cents(pay_run.pay_date.year)
    ).call

    pay_run.paystubs.create!(
      employee: employee,
      regular_hours: result.regular_hours,
      overtime_hours: result.overtime_hours,
      gross_cents: result.gross_cents,
      federal_withholding_cents: result.federal_withholding_cents,
      social_security_cents: result.social_security_cents,
      medicare_cents: result.medicare_cents,
      net_cents: result.net_cents
    )
  end
end
