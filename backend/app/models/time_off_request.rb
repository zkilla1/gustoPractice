class TimeOffRequest < ApplicationRecord
  class InvalidTransition < StandardError; end

  belongs_to :employee

  enum :status, { pending: "pending", approved: "approved", denied: "denied" }, default: "pending", validate: true

  validates :start_date, :end_date, presence: true
  validates :hours, numericality: { greater_than: 0 }
  validate :end_date_not_before_start_date

  # Approving deducts the hours from the employee's PTO balance. Both rows are
  # locked inside one transaction so two managers approving at the same time
  # can't overdraw the balance.
  def approve!
    transaction do
      lock!
      employee.lock!
      raise InvalidTransition, "Only pending requests can be approved (this one is #{status})" unless pending?

      if hours > employee.pto_balance_hours
        errors.add(:hours, "exceed the available PTO balance of #{employee.pto_balance_hours.to_f} hours")
        raise ActiveRecord::RecordInvalid, self
      end

      employee.update!(pto_balance_hours: employee.pto_balance_hours - hours)
      update!(status: "approved", reviewed_at: Time.current)
    end
  end

  def deny!
    transaction do
      lock!
      raise InvalidTransition, "Only pending requests can be denied (this one is #{status})" unless pending?

      update!(status: "denied", reviewed_at: Time.current)
    end
  end

  private

  def end_date_not_before_start_date
    return if start_date.blank? || end_date.blank?

    errors.add(:end_date, "can't be before the start date") if end_date < start_date
  end
end
