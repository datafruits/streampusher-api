require File.expand_path('../boot', __FILE__)

# require 'rails/all'
require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
# require "action_mailbox/engine"
#require "action_text/engine"
#require "action_view/railtie"
#require "action_cable/engine"
# require "sprockets/railtie"
#require "rails/test_unit/railtie"


# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module StreamPusher
  class Application < Rails::Application
    config.api_only = true
    # Settings in config/environments/* take precedence over those specified here.
    # Application configuration should go into files in config/initializers
    # -- all .rb files in that directory are automatically loaded.

    # Set Time.zone default to the specified zone and make Active Record auto-convert to this zone.
    # Run "rake -D time" for a list of tasks for finding time zone names. Default is UTC.
    # config.time_zone = 'Central Time (US & Canada)'

    # The default locale is :en and all translations from config/locales/*.rb,yml are auto loaded.
    # config.i18n.load_path += Dir[Rails.root.join('my', 'locales', '*.{rb,yml}').to_s]
    # config.i18n.default_locale = :de
    #

    config.active_job.queue_adapter = :sidekiq

    config.before_configuration do
      env_file = File.join(Rails.root, 'config', 'application.yml')
      YAML.load(File.open(env_file))[Rails.env].each do |key, value|
        ENV[key.to_s] = value
      end if File.exist?(env_file)
    end

    config.x.liquidsoap = config_for(:liquidsoap)
    if Rails.env.local?
      config.secret_key_base = ENV["SECRET_KEY_BASE"] || Rails.application.credentials.secret_key_base || config_for(:local_signing).secret_key_base
    end

    config.middleware.use ActionDispatch::Cookies
    config.middleware.use ActionDispatch::Session::CookieStore

    config.middleware.use Rack::Deflater, include: ["application/json"],
      if: ->(env, *) { %w[/api/scheduled_shows /api/scheduled_shows.json].include?(env["PATH_INFO"]) }

    config.middleware.insert_before 0, Rack::Cors do
      allow do
        origins '*'
        resource '*', :headers => :any, :methods => [:get, :post, :patch, :put, :options, :delete]
      end
    end
  end
end
