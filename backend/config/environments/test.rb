Rails.application.configure do
  config.enable_reloading = false

  # Eager load in CI so Zeitwerk naming mistakes fail the build.
  config.eager_load = ENV["CI"].present?

  config.consider_all_requests_local = true
  config.action_dispatch.show_exceptions = :rescuable
  config.action_controller.allow_forgery_protection = false

  config.active_support.deprecation = :stderr
end
