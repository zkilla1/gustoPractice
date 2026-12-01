# Keep sensitive values out of the logs. Payroll data includes pay rates.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn, :pay_rate
]
