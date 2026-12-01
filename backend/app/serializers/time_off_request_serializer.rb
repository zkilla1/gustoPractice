module TimeOffRequestSerializer
  def self.call(request)
    {
      id: request.id,
      employee_id: request.employee_id,
      employee_name: request.employee.full_name,
      start_date: request.start_date,
      end_date: request.end_date,
      hours: request.hours.to_f,
      status: request.status,
      reason: request.reason,
      reviewed_at: request.reviewed_at
    }
  end
end
