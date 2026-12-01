require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_record/railtie"
require "action_controller/railtie"

Bundler.require(*Rails.groups)

module PayrollLite
  class Application < Rails::Application
    config.load_defaults 8.0

    # JSON API only: no views, cookies or asset pipeline.
    config.api_only = true

    config.time_zone = "Eastern Time (US & Canada)"

    config.generators do |g|
      g.test_framework :rspec
      g.factory_bot dir: "spec/factories"
    end
  end
end
