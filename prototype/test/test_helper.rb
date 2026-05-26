$LOAD_PATH << 'config'
require 'boot'
require 'rails'
require 'active_record/railtie'
require 'active_storage/engine'
require 'action_controller/railtie'
require 'action_view/railtie'
require 'action_cable/engine'
require 'minitest/autorun'

class ActiveSupport::TestCase
  parallelize_setup do |worker|
    # No-op setup
  end

  teardown do
    ::Event.destroy_all rescue nil
    ::Incident.destroy_all rescue nil
    ::Comment.destroy_all rescue nil
    ::SuppressionRule.destroy_all rescue nil
    ::User.destroy_all rescue nil
  end
end
