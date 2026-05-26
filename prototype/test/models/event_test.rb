require 'test_helper'

class EventModelTest < ActiveSupport::TestCase
  test 'event creation with all required fields' do
    event = Event.new(
      timestamp: Time.current,
      source: 'billing-api',
      severity: 'error',
      environment: 'production',
      message: 'Test message',
      fingerprint: 'test-fp-1'
    )
    assert event.valid?
    assert event.save
  end

  test 'event validation rejects invalid severity' do
    event = Event.new(
      timestamp: Time.current,
      source: 'api',
      severity: 'invalid',
      environment: 'production',
      message: 'Test',
      fingerprint: 'test-fp-2'
    )
    refute event.valid?
  end

  test 'event validation rejects invalid environment' do
    event = Event.new(
      timestamp: Time.current,
      source: 'api',
      severity: 'error',
      environment: 'invalid',
      message: 'Test',
      fingerprint: 'test-fp-3'
    )
    refute event.valid?
  end

  test 'severity priority is set correctly' do
    event = Event.new(
      timestamp: Time.current,
      source: 'api',
      severity: 'critical',
      environment: 'production',
      message: 'Test',
      fingerprint: 'test-fp-4'
    )
    event.save
    assert_equal 4, event.severity_priority
  end

  test 'severity priority for all levels' do
    levels = { info: 1, warning: 2, error: 3, critical: 4 }
    levels.each do |sev, prio|
      event = Event.new(
        timestamp: Time.current,
        source: 'api',
        severity: sev,
        environment: 'production',
        message: 'Test',
        fingerprint: "test-fp-#{sev}"
      )
      assert event.save
      assert_equal prio, event.severity_priority
    end
  end

  test 'metadata serialization' do
    event = Event.new(
      timestamp: Time.current,
      source: 'api',
      severity: 'error',
      environment: 'production',
      message: 'Test',
      fingerprint: 'test-fp-meta',
      metadata: { key: 'value', count: 42 }
    )
    event.save
    assert_equal({ 'key' => 'value', 'count' => 42 }, event.metadata)
  end

  test 'from_params factory method' do
    params = {
      timestamp: Time.current,
      source: 'billing-api',
      severity: 'critical',
      environment: 'production',
      message: 'Critical event',
      fingerprint: 'test-fp-from-params',
      metadata: {}
    }
    event = Event.from_params(params)
    assert event.valid?
    assert_equal 'billing-api', event.source
  end
end
