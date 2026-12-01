# Calculates one employee's paycheck for a single biweekly pay period.
#
# This is a plain Ruby object with no Rails dependencies, so the payroll math
# can be tested in isolation. All money is handled as integer cents to avoid
# floating-point rounding errors (0.1 + 0.2 != 0.3).
#
#   PayrollCalculator.new(
#     pay_type: "hourly",
#     pay_rate_cents: 25_00,          # $25.00/hour
#     weekly_hours: [45, 38],         # hours worked in week 1 and week 2
#     ytd_gross_cents: 50_000_00      # earned so far this year (for the SS cap)
#   ).call
class PayrollCalculator
  PAY_TYPES = %w[hourly salary].freeze
  PAY_PERIODS_PER_YEAR = 26 # biweekly

  # FLSA: overtime is owed for hours over 40 in a *workweek*, not per pay period.
  OVERTIME_THRESHOLD_HOURS = 40
  OVERTIME_MULTIPLIER = Rational(3, 2)

  # 2026 FICA figures (ssa.gov/oact/cola/cbb.html)
  SOCIAL_SECURITY_RATE = Rational("0.062")
  SOCIAL_SECURITY_WAGE_BASE_CENTS = 184_500_00
  MEDICARE_RATE = Rational("0.0145")

  # Simplified flat federal income tax withholding. Real withholding uses the
  # employee's W-4 and IRS Publication 15-T tables. See README "Simplifications".
  FEDERAL_WITHHOLDING_RATE = Rational("0.12")

  DEFAULT_WEEKLY_HOURS = [40, 40].freeze

  Result = Struct.new(
    :regular_hours,
    :overtime_hours,
    :gross_cents,
    :federal_withholding_cents,
    :social_security_cents,
    :medicare_cents,
    :net_cents,
    keyword_init: true
  ) do
    def total_taxes_cents
      federal_withholding_cents + social_security_cents + medicare_cents
    end
  end

  def initialize(pay_type:, pay_rate_cents:, weekly_hours: DEFAULT_WEEKLY_HOURS, ytd_gross_cents: 0)
    @pay_type = pay_type.to_s
    @pay_rate_cents = pay_rate_cents
    @weekly_hours = Array(weekly_hours).map { |h| to_rational(h) }
    @ytd_gross_cents = ytd_gross_cents

    validate!
  end

  def call
    regular_hours, overtime_hours = split_hours
    gross = gross_cents(regular_hours, overtime_hours)

    social_security = social_security_cents(gross)
    medicare = round_cents(gross * MEDICARE_RATE)
    federal = round_cents(gross * FEDERAL_WITHHOLDING_RATE)

    Result.new(
      regular_hours: regular_hours.to_f,
      overtime_hours: overtime_hours.to_f,
      gross_cents: gross,
      federal_withholding_cents: federal,
      social_security_cents: social_security,
      medicare_cents: medicare,
      net_cents: gross - federal - social_security - medicare
    )
  end

  private

  attr_reader :pay_type, :pay_rate_cents, :weekly_hours, :ytd_gross_cents

  def validate!
    raise ArgumentError, "pay_type must be one of #{PAY_TYPES.join(', ')}" unless PAY_TYPES.include?(pay_type)
    raise ArgumentError, "pay_rate_cents must be a positive integer" unless pay_rate_cents.is_a?(Integer) && pay_rate_cents.positive?
    raise ArgumentError, "weekly_hours cannot be negative" if weekly_hours.any?(&:negative?)
    raise ArgumentError, "ytd_gross_cents cannot be negative" if ytd_gross_cents.negative?
  end

  # Returns [regular_hours, overtime_hours]. Salaried employees are treated as
  # overtime-exempt, so all of their hours count as regular.
  def split_hours
    return [weekly_hours.sum(Rational(0)), Rational(0)] if pay_type == "salary"

    weekly_hours.reduce([Rational(0), Rational(0)]) do |(regular, overtime), hours|
      regular_for_week = [hours, OVERTIME_THRESHOLD_HOURS].min
      [regular + regular_for_week, overtime + (hours - regular_for_week)]
    end
  end

  def gross_cents(regular_hours, overtime_hours)
    if pay_type == "salary"
      # pay_rate_cents is the annual salary
      round_cents(Rational(pay_rate_cents, PAY_PERIODS_PER_YEAR))
    else
      # pay_rate_cents is the hourly rate
      round_cents((pay_rate_cents * regular_hours) + (pay_rate_cents * OVERTIME_MULTIPLIER * overtime_hours))
    end
  end

  # Social Security stops once year-to-date wages hit the annual wage base.
  def social_security_cents(gross)
    remaining_taxable = [SOCIAL_SECURITY_WAGE_BASE_CENTS - ytd_gross_cents, 0].max
    taxable = [gross, remaining_taxable].min
    round_cents(taxable * SOCIAL_SECURITY_RATE)
  end

  # Rational keeps intermediate math exact; we only round once, to whole cents.
  def round_cents(amount)
    amount.round(half: :up).to_i
  end

  # Floats like 37.3 can't be represented exactly, so go through the string.
  def to_rational(value)
    value.is_a?(Float) ? Rational(value.to_s) : value.to_r
  end
end
