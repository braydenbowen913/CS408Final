require_relative "boot"
require "rails"
require "active_record/railtie"
require "action_view/railtie"
require "action_controller/railtie"
require "rails/test_unit/railtie"
Bundler.require(*Rails.groups)

module Nexus
  class Application < Rails::Application
    config.load_defaults 7.2
    config.filter_parameters += [:starting_value, :current_value, :target_value, :unit, :deadline]
    config.filter_parameters += [:password, :password_confirmation, :title, :content, :name, :q, :notes, :description, :weight, :repetitions, :muscle_group, :amount, :opening_balance, :account_type]
    config.eager_load = ENV["RAILS_ENV"] == "production"
    config.secret_key_base = ENV.fetch("SECRET_KEY_BASE") {
      raise "SECRET_KEY_BASE is required in production" if ENV["RAILS_ENV"] == "production"
      "development-only-" * 8
    }
    config.hosts.clear if ENV["RAILS_ENV"] == "production"
    config.logger = ActiveSupport::Logger.new($stdout)
  end
end
