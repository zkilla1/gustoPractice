class Paystub < ApplicationRecord
  belongs_to :pay_run
  belongs_to :employee

  validates :employee_id, uniqueness: { scope: :pay_run_id }
  validates :gross_cents, :federal_withholding_cents, :social_security_cents, :medicare_cents,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :net_cents, numericality: { only_integer: true }

  def total_taxes_cents
    federal_withholding_cents + social_security_cents + medicare_cents
  end
end
