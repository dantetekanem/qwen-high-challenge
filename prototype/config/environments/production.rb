Rails.application.configure do
  config.cache_classes = true
  config.eager_load = false
  config.public_file_server.enabled = true
  config.public_file_server.headers = {
    'Cache-Control' => 'public, max-age=3600'
  }
  config.consider_all_requests_local = true
  config.action_controller.perform_caching = false
  config.action_dispatch.show_exceptions = :none
  config.active_support.deprecation = :log
  config.active_support.disallowed_deprecation = :raise
  config.active_support.disallowed_deprecation_warnings = []
  config.log_level = :debug
  config.session_store :cookie_store, key: '_ops-lens_session', expire_after: 24.hours
  config.middleware.insert 0, ActionDispatch::Cookies
  config.middleware.insert 0, config.session_store, config.session_options
end
