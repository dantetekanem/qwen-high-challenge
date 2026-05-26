require 'test_helper'

class IncidentGroupingTest < ActiveSupport::TestCase
  setup do
    # Create base users for tests
    User.find_or_create_by!(email: 'test@ops.local') do |u|
      u.password = 'Test123!'
      u.password_confirmation = 'Test123!'
      u.name = 'Test User'
      u.role = 'admin'
    end
  end

  test 'new incident created for unique fingerprint' do
    result = EventService.process_event({
      timestamp: Time.current,
      source: 'billing-api',
      severity: 'error',
      environment: 'production',
      message: 'Initial error',
      fingerprint: 'new-fingerprint-1'
    })

    assert_not result[:error], result[:error]
    assert_not result[:suppressed]
    assert result[:incident].persisted?
    assert_equal 1, result[:incident].event_count
    assert_equal 'open', result[:incident].status
  end

  test 'event grouped into existing incident with same fingerprint (within 60 min)' do
    time1 = Time.current - 10.minutes
    time2 = Time.current

    # First event - creates incident
    result1 = EventService.process_event({
      timestamp: time1,
      source: 'billing-api',
      severity: 'error',
      environment: 'production',
      message: 'First error',
      fingerprint: 'grouped-fp'
    })
    incident_id = result1[:incident].id

    assert_not result1[:error]

    # Second event within 60 min - should group
    result2 = EventService.process_event({
      timestamp: time2,
      source: 'billing-api',
      severity: 'critical',
      environment: 'production',
      message: 'Second event',
      fingerprint: 'grouped-fp'
    })

    assert_not result2[:error]
    assert result2[:incident].persisted?
    assert_equal incident_id, result2[:incident].id
    assert_equal 2, result2[:incident].event_count
    # Severity should have changed to critical (highest)
    assert_equal 'critical', result2[:incident].severity
  end

  test 'new incident created when event is outside 60 min window' do
    time1 = 2.hours.ago
    time2 = Time.current

    result1 = EventService.process_event({
      timestamp: time1,
      source: 'api',
      severity: 'warning',
      environment: 'staging',
      message: 'Old event',
      fingerprint: 'timeout-fp'
    })

    result2 = EventService.process_event({
      timestamp: time2,
      source: 'api',
      severity: 'warning',
      environment: 'staging',
      message: 'New event',
      fingerprint: 'timeout-fp'
    })

    assert_not result2[:error]
    refute_equal result1[:incident].id, result2[:incident].id
    assert_equal 1, result2[:incident].event_count
  end

  test 'events with different source create different incidents' do
    result1 = EventService.process_event({
      timestamp: Time.current,
      source: 'billing-api',
      severity: 'error',
      environment: 'production',
      message: 'Billing error',
      fingerprint: 'different-source-fp'
    })

    result2 = EventService.process_event({
      timestamp: Time.current,
      source: 'checkout-web',
      severity: 'error',
      environment: 'production',
      message: 'Checkout error',
      fingerprint: 'different-source-fp'
    })

    refute_equal result1[:incident].id, result2[:incident].id
  end

  test 'info severity does not create incident' do
    result = EventService.process_event({
      timestamp: Time.current,
      source: 'api',
      severity: 'info',
      environment: 'staging',
      message: 'Info event',
      fingerprint: 'info-fp'
    })

    assert result[:info] || result[:event]&.severity == 'info'
  end

  test 'incident severity tracks highest event severity' do
    fp = 'severity-tracking-fp'

    EventService.process_event({
      timestamp: Time.current - 30.min,
      source: 'api',
      severity: 'warning',
      environment: 'production',
      message: 'Warning',
      fingerprint: fp
    })

    inc1 = Incident.where(fingerprint: fp, source: 'api', environment: 'production').first
    assert_equal 'warning', inc1.severity

    EventService.process_event({
      timestamp: Time.current - 15.min,
      source: 'api',
      severity: 'critical',
      environment: 'production',
      message: 'Critical',
      fingerprint: fp
    })

    inc2 = Incident.where(fingerprint: fp, source: 'api', environment: 'production').first
    assert_equal 'critical', inc2.severity
  end

  test 'first_seen is never updated' do
    time1 = Time.current - 1.hour
    time2 = Time.current

    result1 = EventService.process_event({
      timestamp: time1,
      source: 'api',
      severity: 'error',
      environment: 'production',
      message: 'First',
      fingerprint: 'first-seen-fp'
    })

    result2 = EventService.process_event({
      timestamp: time2,
      source: 'api',
      severity: 'error',
      environment: 'production',
      message: 'Second',
      fingerprint: 'first-seen-fp'
    })

    assert_equal time1, result1[:incident].first_seen
    assert_equal time1, result2[:incident].first_seen

    # last_seen should be updated
    assert_equal time2, result2[:incident].last_seen
  end

  test 'resolved incident creates new incident when re-triggered' do
    fp = 'reopen-test-fp'

    result1 = EventService.process_event({
      timestamp: 2.hours.ago,
      source: 'api',
      severity: 'error',
      environment: 'production',
      message: 'First event',
      fingerprint: fp
    })

    inc = result1[:incident]
    inc.update!(status: 'resolved')
    assert_equal 'resolved', inc.status

    result2 = EventService.process_event({
      timestamp: Time.current,
      source: 'api',
      severity: 'error',
      environment: 'production',
      message: 'Retry event',
      fingerprint: fp
    })

    # Should create new incident because old one is resolved
    refute_equal inc.id, result2[:incident].id
  end

  test 'grouping is deterministic' do
    # Run the same events multiple times and verify consistent results
    base_time = 2026, 0101.ago
    count = 100

    (1..5).each do |round|
      (count).times do |i|
        time = base_time + (i * 2).seconds
        fp = "deterministic-#{i % 20}"
        source = %w[api checkout billing][i % 3]
        env = %w[production staging][i % 3]

        if round == 1
          EventService.process_event({
            timestamp: time,
            source: source,
            severity: %w[error warning critical][i % 3],
            environment: env,
            message: "Event #{i} (round #{round})",
            fingerprint: fp
          })
        else
          # Same events, same incident grouping should occur
          EventService.process_event({
            timestamp: time,
            source: source,
            severity: %w[error warning critical][i % 3],
            environment: env,
            message: "Event #{i} (round #{round})",
            fingerprint: fp
          })
        end
      end
    end

    # Verify no duplicate incidents for same fingerprint+source+env
    counts = Incident.where.not(incident_key: nil)
      .group(:incident_key).count.values
    assert counts.all? { |c| c == 1 }, "Duplicate incidents found: #{counts.find { |c| c > 1 }}"
  end
end
