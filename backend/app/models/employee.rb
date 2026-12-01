class Employee < ApplicationRecord
  has_many :paystubs, dependent: :restrict_with_error
  has_many :time_off_requests, dependent: :destroy

  enum :pay_type, { hourly: "hourly", salary: "salary" }, validate: true

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :first_name, :last_name, presence: true
  validates :email, presence: true,
                    uniqueness: { case_sensitive: false },
                    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :pay_rate_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :pto_balance_hours, numericality: { greater_than_or_equal_to: 0 }

  scope :active, -> { where(active: true) }

  def full_name
    "#{first_name} #{last_name}"
  end

  # Gross wages already paid this calendar year. Used to stop Social Security
  # withholding once the employee passes the annual wage base.
  def ytd_gross_cents(year)
    paystubs
      .joins(:pay_run)
      .merge(PayRun.processed)
      .where(pay_runs: { pay_date: Date.new(year).all_year })
      .sum(:gross_cents)
  end
end
