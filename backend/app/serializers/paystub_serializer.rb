module PaystubSerializer
  def self.call(paystub)
    {
      id: paystub.id,
      employee_id: paystub.employee_id,
      employee_name: paystub.employee.full_name,
      regular_hours: paystub.regular_hours.to_f,
      overtime_hours: paystub.overtime_hours.to_f,
      gross_cents: paystub.gross_cents,
      federal_withholding_cents: paystub.federal_withholding_cents,
      social_security_cents: paystub.social_security_cents,
      medicare_cents: paystub.medicare_cents,
      net_cents: paystub.net_cents
    }
  end
end
