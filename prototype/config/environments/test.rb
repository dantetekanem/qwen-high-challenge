# test_helper.rb for Rails 8 - test configuration
require 'rails/test_unit/runner'

Rails.application.configure do
  config.cache_classes = false
  config.eager_load = false
  config.public_file_server.enabled = true
  config.consider_all_requests_local = true
  config.action_controller.perform_caching = false
  config.action_dispatch.show_exceptions = :rescuable
  config.active_support.deprecation = :stderr
  config.log_level = :fatal
  config.active_record.migration_error = :page_load
  config.active_record.verbose_query_logs = true
  config.web_console.development = true
end
