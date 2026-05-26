require 'test_helper'

class EventIngestionTest < ActiveSupport::TestCase
  test 'process_event with valid payload' do
    result = EventService.process_event({
      timestamp: Time.current,
      source: 'billing-api',
      severity: 'error',
      environment: 'production',
      message: 'Payment failure',
      fingerprint: 'api-ingest-fp-1'
    })

    refute_nil result[:event]
    assert result[:event].persisted?
  end

  test 'process_event rejects invalid payload' do
    result = EventService.process_event({
      source: '',  # blank source
      severity: 'error',
      environment: 'production',
      message: 'Payment failure',
      fingerprint: 'api-ingest-fp-2'
    })

    assert result[:error]
    refute result[:event].persisted?
  end

  test 'process_event with malformed payload' do
    result = EventService.process_event({
      timestamp: 'not-a-date',
      source: 'api',
      severity: 'error',
      environment: 'production',
      message: 'Test',
      fingerprint: 'api-ingest-fp-3'
    })

    assert result[:error]
  end

  test 'batch ingestion processes multiple events' do
    events = [
      {
        timestamp: Time.current,
        source: 'billing-api',
        severity: 'error',
        environment: 'production',
        message: 'Event 1',
        fingerprint: 'batch-fp-1'
      },
      {
        timestamp: Time.current + 1.minute,
        source: 'billing-api',
        severity: 'critical',
        environment: 'production',
        message: 'Event 2',
        fingerprint: 'batch-fp-1'
      },
      {
        timestamp: Time.current + 2.minutes,
        source: 'billing-api',
        severity: 'error',
        environment: 'production',
        message: 'Event 3',
        fingerprint: 'batch-fp-2',
        metadata: { region: 'us-east-1' }
      }
    ]

    result = EventService.import_batch(events)
    
    assert_equal 3, result[:total]
    assert result[:created] > 0 || result[:incidents_created] > 0
    assert_equal 0, result[:errors].size
  end

  test 'batch ingestion handles invalid events gracefully' do
    events = [
      {
        timestamp: Time.current,
        source: 'billing-api',
        severity: 'error',
        environment: 'production',
        message: 'Valid event',
        fingerprint: 'batch-invalid-fp-1'
      },
      {
        timestamp: Time.current,
        source: '',
        severity: 'error',
        environment: 'production',
        message: 'Invalid event (blank source)',
        fingerprint: 'batch-invalid-fp-2'
      },
      {
        timestamp: Time.current,
        source: 'billing-api',
        severity: 'critical',
        environment: 'production',
        message: 'Another valid event',
        fingerprint: 'batch-invalid-fp-3'
      }
    ]

    result = EventService.import_batch(events)
    
    assert_equal 2, result[:total]
    assert_equal 1, result[:errors].size
    assert_equal 2, result[:total] # total events successfully processed
  end
end
