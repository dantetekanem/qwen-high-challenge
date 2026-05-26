require 'test_helper'

class SuppressionRuleTest < ActiveSupport::TestCase
  setup do
    @rule = SuppressionRule.new(
      name: 'test-rule',
      enabled: true,
      source_match: ['billing-api'],
      severity_match: ['warning'],
      environment_match: ['staging'],
      starts_at: '00:00',
      ends_at: '06:00',
      message_contains: 'Known noisy'
    )
  end

  test 'suppression rule validates required fields' do
    assert @rule.valid?
  end

  test 'suppression rule requires unique name' do
    @rule.save!
    dup = SuppressionRule.new(@rule.attributes.except('id', 'created_at', 'updated_at'))
    dup[:name] = 'test-rule'
    refute dup.valid?
  end

  test 'rule matches event within time window' do
    rule = SuppressionRule.create!(
      name: 'daily-rule',
      enabled: true,
      source_match: ['billing-api', 'checkout-web'],
      severity_match: ['warning'],
      environment_match: ['staging'],
      starts_at: '10:00',
      ends_at: '14:00'
    )

    event = Event.new(
      timestamp: Time.current.in_time_zone('Eastern Time (US & Canada)').beginning_of_day + 12.hours,
      source: 'billing-api',
      severity: 'warning',
      environment: 'staging',
      message: 'This should be suppressed',
      fingerprint: 'suppress-test-1'
    )

    assert rule.matches?(event)
  end

  test 'rule does not match event outside time window' do
    rule = SuppressionRule.create!(
      name: 'night-rule',
      enabled: true,
      source_match: ['*'],
      severity_match: ['warning'],
      environment_match: ['*'],
      starts_at: '23:00',
      ends_at: '06:00'
    )

    event = Event.new(
      timestamp: Time.current.in_time_zone('Eastern Time (US & Canada)').beginning_of_day + 10.hours,
      source: 'api',
      severity: 'warning',
      environment: 'production',
      message: 'Should not be suppressed',
      fingerprint: 'suppress-test-2'
    )

    refute rule.matches?(event)
  end

  test 'disabled rule does not suppress' do
    rule = SuppressionRule.create!(
      name: 'disabled-rule',
      enabled: false,
      source_match: ['*'],
      severity_match: ['*'],
      environment_match: ['*'],
      starts_at: '00:00',
      ends_at: '23:59'
    )

    event = Event.new(
      timestamp: Time.current,
      source: 'billing-api',
      severity: 'critical',
      environment: 'production',
      message: 'Should NOT be masked',
      fingerprint: 'suppress-test-3'
    )

    refute rule.matches?(event)
  end

  test 'wildcard source match (* matches anything)' do
    rule = SuppressionRule.create!(
      name: 'wildcard-source-rule',
      enabled: true,
      source_match: ['*'],
      severity_match: ['warning'],
      environment_match: ['staging'],
      starts_at: '00:00',
      ends_at: '23:59'
    )

    event = Event.new(
      timestamp: Time.current,
      source: 'any-service',
      severity: 'warning',
      environment: 'staging',
      message: 'Should match wildcard',
      fingerprint: 'wildcard-test-1'
    )

    assert rule.matches?(event)
  end

  test 'message contains matcher works' do
    rule = SuppressionRule.create!(
      name: 'message-rule',
      enabled: true,
      source_match: ['billing-api'],
      severity_match: ['warning'],
      environment_match: ['staging'],
      starts_at: '00:00',
      ends_at: '06:00',
      message_contains: 'Known noisy'
    )

    event = Event.new(
      timestamp: Time.current.in_time_zone('Eastern Time (US & Canada)').beginning_of_day + 3.hours,
      source: 'billing-api',
      severity: 'warning',
      environment: 'staging',
      message: 'Known noisy warning during nightly reconciliation',
      fingerprint: 'msg-test-1'
    )

    assert rule.matches?(event)

    event2 = Event.new(
      timestamp: Time.current.in_time_zone('Eastern Time (US & Canada)').beginning_of_day + 3.hours,
      source: 'billing-api',
      severity: 'warning',
      environment: 'staging',
      message: 'Unexpected warning about something else',
      fingerprint: 'msg-test-2'
    )

    refute rule.matches?(event2)
  end

  test 'suppression rule evaluation from EventService' do
    SuppressionRule.create!(
      name: 'billing-staging-noise',
      enabled: true,
      source_match: ['billing-api'],
      severity_match: ['warning'],
      environment_match: ['staging'],
      starts_at: '00:00',
      ends_at: '06:00'
    )

    result = EventService.process_event({
      timestamp: Time.current.in_time_zone('Eastern Time (US & Canada)').beginning_of_day + 2.hours,
      source: 'billing-api',
      severity: 'warning',
      environment: 'staging',
      message: 'Known noisy warning during reconciliation',
      fingerprint: 'suppression-eval-test'
    })

    assert result[:suppressed], "Event should have been suppressed by the rule"
  end
end

class SuppressionRuleIntegrationTest < ActiveSupport::TestCase
  test 'suppressed event does not create incident' do
    SuppressionRule.create!(
      name: 'test-suppress',
      enabled: true,
      source_match: ['billing-api'],
      severity_match: ['warning'],
      environment_match: ['staging'],
      starts_at: '00:00',
      ends_at: '06:00'
    )

    count = Incident.count
    result = EventService.process_event({
      timestamp: Time.current.in_time_zone('Eastern Time (US & Canada)').beginning_of_day + 2.hours,
      source: 'billing-api',
      severity: 'warning',
      environment: 'staging',
      message: 'Noisy warning',
      fingerprint: 'no-incident-fp-1'
    })

    assert_equal count, Incident.count, "Incident should not have been created"
    assert result[:suppressed]
  end

  test 'non-matching event created incident despite presence of suppression rules' do
    SuppressionRule.create!(
      name: 'billing-staging-noise',
      enabled: true,
      source_match: ['billing-api'],
      severity_match: ['warning'],
      environment_match: ['staging'],
      starts_at: '00:00',
      ends_at: '06:00'
    )

    result = EventService.process_event({
      timestamp: Time.current,
      source: 'billing-api',
      severity: 'error',
      environment: 'production',
      message: 'Error event - should NOT be suppressed',
      fingerprint: 'not-suppressed-fp'
    })

    refute result[:suppressed]
    assert_includes %w[error critical], result[:incident].severity
  end

  test 'non-matching event created incident despite presence of suppression rule - same source different env' do
    SuppressionRule.create!(
      name: 'billing-strict',
      enabled: true,
      source_match: ['billing-api'],
      severity_match: ['*'],
      environment_match: ['staging'],
      starts_at: '00:00',
      ends_at: '23:59'
    )

    result = EventService.process_event({
      timestamp: Time.current,
      source: 'billing-api',
      severity: 'warning',
      environment: 'production',
      message: 'Should not be suppressed',
      fingerprint: 'env-test-fp'
    })

    refute result[:suppressed]
    assert result[:incident].persisted?
  end
end
