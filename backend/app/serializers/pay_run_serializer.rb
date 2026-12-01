module PayRunSerializer
  def self.call(pay_run, include_paystubs: false)
    json = {
      id: pay_run.id,
      period_start: pay_run.period_start,
      period_end: pay_run.period_end,
      pay_date: pay_run.pay_date,
      status: pay_run.status,
      total_gross_cents: pay_run.total_gross_cents,
      total_net_cents: pay_run.total_net_cents,
      processed_at: pay_run.processed_at
    }
    json[:paystubs] = pay_run.paystubs.map { |paystub| PaystubSerializer.call(paystub) } if include_paystubs
    json
  end
end
