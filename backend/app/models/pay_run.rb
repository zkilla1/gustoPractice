class PayRun < ApplicationRecord
  has_many :paystubs, dependent: :destroy
  has_many :employees, through: :paystubs

  enum :status, { draft: "draft", processed: "processed" }, default: "draft", validate: true

  validates :period_start, :period_end, :pay_date, presence: true
  validates :period_start, uniqueness: { scope: :period_end, message: "already has a pay run for this period" }
  validate :period_end_after_period_start
  validate :pay_date_on_or_after_period_end

  private

  def period_end_after_period_start
    return if period_start.blank? || period_end.blank?

    errors.add(:period_end, "must be after the period start") if period_end <= period_start
  end

  def pay_date_on_or_after_period_end
    return if pay_date.blank? || period_end.blank?

    errors.add(:pay_date, "can't be before the period ends") if pay_date < period_end
  end
end
