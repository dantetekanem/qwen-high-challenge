require 'test_helper'

class StatusTransitionTest < ActiveSupport::TestCase
  setup do
    # Create test users
    User.find_or_create_by!(email: 'status-admin@ops.local') do |u|
      u.password = 'Admin123!'
      u.password_confirmation = 'Admin123!'
      u.name = 'Status Admin'
      u.role = 'admin'
    end
    User.find_or_create_by!(email: 'status-responder@ops.local') do |u|
      u.password = 'Responder123!'
      u.password_confirmation = 'Responder123!'
      u.name = 'Status Responder'
      u.role = 'responder'
    end

    @incident = Incident.create!(
      fingerprint: 'status-test-fp',
      source: 'api',
      environment: 'production',
      severity: 'error',
      severity_priority: 3,
      first_seen: Time.current,
      last_seen: Time.current,
      event_count: 1
    )

    # Add initial event
    event = Event.new(
      timestamp: Time.current,
      source: 'api',
      severity: 'error',
      environment: 'production',
      message: 'Initial event',
      fingerprint: 'status-test-fp'
    )
    event.save
    @incident.add_event(event)
  end

  test 'incident starts as open' do
    assert_equal 'open', @incident.status
  end

  test 'can transition from open to acknowledged' do
    assert @incident.can_transition_to?('acknowledged')
    @incident.transition_to('acknowledged')
    assert_equal 'acknowledged', @incident.reload.status
  end

  test 'can transition from acknowledged to resolved' do
    @incident.update!(status: 'acknowledged')
    assert @incident.can_transition_to?('resolved')
    @incident.transition_to('resolved')
    assert_equal 'resolved', @incident.reload.status
  end

  test 'can transition from resolved back to open' do
    @incident.update!(status: 'resolved')
    assert @incident.can_transition_to?('open')
    @incident.transition_to('open')
    assert_equal 'open', @incident.reload.status
  end

  test 'cannot transition from open directly to resolved' do
    refute @incident.can_transition_to?('resolved')
    result = @incident.transition_to('resolved')
    assert_equal false, result
  end

  test 'status transition creates timeline entry' do
    @incident.transition_to('acknowledged')
    timeline = @incident.timeline
    assert timeline.any? { |e| e[:type] == 'status_change' }
  end

  test 'transition from acknowledged to open' do
    @incident.update!(status: 'acknowledged')
    assert @incident.can_transition_to?('open')
    @incident.transition_to('open')
    assert_equal 'open', @incident.reload.status
  end
end
