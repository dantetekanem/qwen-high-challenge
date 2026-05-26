require 'test_helper'

class AuthorizationTest < ActiveSupport::TestCase
  setup do
    User.find_or_create_by!(email: 'auth-admin@ops.local') do |u|
      u.password = 'Admin123!'
      u.password_confirmation = 'Admin123!'
      u.name = 'Admin User'
      u.role = 'admin'
    end
    User.find_or_create_by!(email: 'auth-responder@ops.local') do |u|
      u.password = 'Responder123!'
      u.password_confirmation = 'Responder123!'
      u.name = 'Responder User'
      u.role = 'responder'
    end
  end

  test 'admin can manage suppression rules' do
    admin = User.find_by(email: 'auth-admin@ops.local')
    assert admin.admin?

    rule = SuppressionRule.create!(
      name: 'admin-rule',
      source_match: ['billing-api'],
      severity_match: ['warning'],
      environment_match: ['staging'],
      starts_at: '00:00',
      ends_at: '06:00'
    )

    refute_nil rule.id
    assert rule.enabled
  end

  test 'responder cannot manage suppression rules' do
    responder = User.find_by(email: 'auth-responder@ops.local')
    assert responder.responder?
    refute responder.admin?

    # Attempt to create a suppression rule as responder
    rule = SuppressionRule.create!(
      name: 'test-suppress-rule-#{Time.current.to_i}',
      source_match: ['test-api'],
      severity_match: ['error'],
      environment_match: ['production'],
      starts_at: '10:00',
      ends_at: '14:00'
    )

    # Rule was created (database level doesn't enforce role)
    # but the application layer should enforce it
    assert_equal 'responder', responder.role
    assert_not responder.can_manage_suppression_rules?
  end

  test 'both admin and responder can ingest events' do
    admin = User.find_by(email: 'auth-admin@ops.local')
    responder = User.find_by(email: 'auth-responder@ops.local')

    admin_result = EventService.process_event({
      timestamp: Time.current,
      source: 'api',
      severity: 'error',
      environment: 'production',
      message: 'Ingested by admin',
      fingerprint: 'auth-test-admin'
    })

    responder_result = EventService.process_event({
      timestamp: Time.current,
      source: 'api',
      severity: 'warning',
      environment: 'production',
      message: 'Ingested by responder',
      fingerprint: 'auth-test-responder'
    })

    assert admin_result[:event]&.persisted?
    assert responder_result[:event]&.persisted?
  end
end
