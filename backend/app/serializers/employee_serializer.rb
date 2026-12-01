module EmployeeSerializer
  def self.call(employee)
    {
      id: employee.id,
      first_name: employee.first_name,
      last_name: employee.last_name,
      full_name: employee.full_name,
      email: employee.email,
      title: employee.title,
      pay_type: employee.pay_type,
      pay_rate_cents: employee.pay_rate_cents,
      pto_balance_hours: employee.pto_balance_hours.to_f,
      active: employee.active
    }
  end
end
