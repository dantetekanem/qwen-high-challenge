require 'test_helper'

class IncidentTest < ActiveSupport::TestCase
  test 'creates incident with correct defaults' do
    incident = Incident.new(
      incident_key: 'test-key',
      fingerprint: 'test-fp',
      source: 'api',
      environment: 'production',
      severity: 'error',
      severity_priority: 3,
      first_seen: Time.current,
      last_seen: Time.current
    )
    assert incident.valid?
    assert_equal 'open', incident.status
  end

  test 'status transitions' do
    incident = incident_create_test_instance
    assert_equal 'open', incident.status

    assert incident.can_transition_to?('acknowledged')
    incident.transition_to('acknowledged')
    assert_equal 'acknowledged', incident.reload.status

    assert incident.can_transition_to?('resolved')
    incident.transition_to('resolved')
    assert_equal 'resolved', incident.reload.status

    assert incident.can_transition_to?('open')
    incident.transition_to('open')
    assert_equal 'open', incident.reload.status
  end

  test 'cannot transition open to resolved directly' do
    incident = incident_create_test_instance
    refute incident.can_transition_to?('resolved')
    inc_result = incident.transition_to('resolved')
    assert_equal false, inc_result
  end

  test 'timeline includes events and comments' do
    incident = incident_create_test_instance
    event = Event.new(
      timestamp: Time.current,
      source: incident.source,
      severity: 'critical',
      environment: incident.environment,
      message: 'Test event',
      fingerprint: incident.fingerprint
    )
    event.save
    incident.add_event(event)
    incident.comments.create!(
      content: 'Test comment'
    )

    timeline = incident.timeline
    assert timeline.any? { |e| e[:type] == 'event' }
    assert timeline.any? { |e| e[:type] == 'status_change' }
  end

  test 'probable root cause returns highest severity event' do
    incident = incident_create_test_instance

    Event.new(
      timestamp: Time.current - 1.hour,
      source: incident.source,
      severity: 'warning',
      environment: incident.environment,
      message: 'Early warning',
      fingerprint: incident.fingerprint
    ).tap { |e| e.save; incident.add_event(e) }

    event = Event.new(
      timestamp: Time.current - 30.minutes,
      source: incident.source,
      severity: 'critical',
      environment: incident.environment,
      message: 'Critical root cause',
      fingerprint: incident.fingerprint
    )
    event.save
    incident.add_event(event)

    cause = incident.probable_root_cause
    assert_equal 'critical', cause.severity
  end

  test 'event_count is updated on add_event' do
    incident = incident_create_test_instance
    assert_equal 1, incident.event_count

    event = Event.new(
      timestamp: Time.current,
      source: incident.source,
      severity: 'error',
      environment: incident.environment,
      message: 'Additional event',
      fingerprint: incident.fingerprint
    )
    event.save
    incident.add_event(event)

    assert_equal 2, incident.event_count
  end

  test 'filters correctly' do
    Incident.create!(
      incident_key: 'filter-test-1',
      fingerprint: 'filter-fp',
      source: 'api',
      environment: 'production',
      severity: 'critical',
      severity_priority: 4,
      first_seen: Time.current,
      last_seen: Time.current,
      event_count: 1
    )

    filtered = Incident.filtered_by(severity: 'critical')
    assert_equal 1, filtered.count

    filtered2 = Incident.filtered_by(severity: 'error')
    refute filtered2.any?
  end

  test 'sort_by severity works' do
    Incident.create!(
      incident_key: 'sort-test-warn',
      fingerprint: 'sort-fp',
      source: 'api',
      environment: 'staging',
      severity: 'warning',
      severity_priority: 2,
      first_seen: Time.current - 1.hour,
      last_seen: Time.current - 1.hour,
      event_count: 1
    )

    sorted = Incident.sort_by('severity')
    first = sorted.first
    assert_equal 4, first.severity_priority
  end

  private

  def incident_create_test_instance
    Incident.create!(
      incident_key: 'test-inc-1',
      fingerprint: 'test-fp-1',
      source: 'api',
      environment: 'production',
      severity: 'error',
      severity_priority: 3,
      first_seen: Time.current,
      last_seen: Time.current,
      event_count: 1
    )
  end
end
