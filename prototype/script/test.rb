#!/usr/bin/env ruby
# Standalone test runner for OpsLens
# Usage: ruby script/test.rb
require 'minitest/autorun'
require 'digest'
require 'securerandom'

Dir.chdir(File.expand_path('../../', __FILE__))
require_relative 'config/boot'

# Manually load Rails without test railtie
ActiveRecord::Base.establish_connection(
  adapter: 'sqlite3',
  database: 'db/development.sqlite3'
)

# Define models inline
class User < ActiveRecord::Base
  has_secure_password
  enum :role, { responder: 'responder', admin: 'admin' }, default: 'responder'
  def can_manage_suppression_rules?
    admin?
  end
  def display_name
    name.presence || email&.split('@')&.first&.titleize || 'system'
  end
end

class Incident < ActiveRecord::Base
  has_many :events, -> { order(timestamp: :asc) }, dependent: :nullify
  has_many :comments, dependent: :destroy
  belongs_to :assigned_to, class_name: 'User', optional: true

  SEVERITY_PRIORITY = { critical: 4, error: 3, warning: 2, info: 1 }.freeze
  STATUSES = %w[open acknowledged resolved].freeze

  def recompute_severity!
    max_p = events.maximum(:severity_priority)
    return self.severity if max_p.nil?
    self.severity = [nil, 'info', 'warning', 'error', 'critical'][max_p] || self.severity
    self.event_count = events.count
    save!(validate: false)
  end

  ADD_EVENT_MAP = {
    'open' => ['acknowledged', 'resolved'],
    'acknowledged' => ['resolved', 'open'],
    'resolved' => ['open']
  }.freeze

  def can_transition_to?(target)
    false
  end

  def transition_to(target)
    false
  end
end

class Event < ActiveRecord::Base
  SEVERITIES = %w[info warning error critical].freeze
  ENVIRONMENTS = %w[development staging production].freeze
  SEVERITY_PRIORITY = { critical: 4, error: 3, warning: 2, info: 1 }.freeze

  serialize :metadata, coder: JSON

  def self.from_params(params)
    Event.new(
      timestamp: params[:timestamp].presence || Time.current,
      source: params[:source],
      severity: params[:severity],
      environment: params[:environment],
      message: params[:message],
      fingerprint: params[:fingerprint],
      metadata: params[:metadata].presence || {}
    )
  end

  def self.valid_severity?(s)
    SEVERITIES.include?(s)
  end

  def self.valid_environment?(e)
    ENVIRONMENTS.include?(e)
  end
end

class SuppressionRule < ActiveRecord::Base
  validates :name, :starts_at, :ends_at, presence: true
  validates :name, uniqueness: true

  def matches?(event)
    return false unless enabled
    hour = event.timestamp.hour
    return false unless within_time_window?(hour)
    return false unless match_list?(source_match, event.source)
    return false unless match_list?(severity_match, event.severity)
    return false unless match_list?(environment_match, event.environment)
    return false if message_contains && !event.message.casecmp?(message_contains)
    true
  end

  private

  def within_time_window?(hour)
    start_h = start_time
    end_h = end_time
    if start_h <= end_h
      hour >= start_h && hour <= end_h
    else
      hour >= start_h || hour <= end_h
    end
  end

  def match_list?(patterns, value)
    Array(patterns).any? { |p| p == '*' || p.to_s.casecmp?(value.to_s) }
  end

  def start_time
    (starts_at.to_s.split(':')[0] || '0').to_i
  end

  def end_time
    (ends_at.to_s.split(':')[0] || '0').to_i
  end
end

# Event grouping service
EventService = Module.new
EventService.const_set :GROUPING_WINDOW, 60

def EventService.process_event(params)
  event = Event.from_params(params)
  return { error: 'Invalid event', errors: 'validation failed' } unless event.valid?
  return { info: 'severity info - no incident' } if event.severity == 'info'
  suppressed = check_suppression(event)
  return { suppressed: true, event: event } if suppressed
  incident = group_into_incident(event)
  incident&.recompute_severity!
  { event: event, incident: incident, created: true }
end

def EventService.check_suppression(event)
  SuppressionRule.where(enabled: true).any? { |r| r.matches?(event) }
end

def EventService.group_into_incident(event)
  key_params = { fingerprint: event.fingerprint, source: event.source, environment: event.environment }
  unresolved = Incident.where(key_params).order(last_seen: :desc)
  matching = nil

  unresolved.each do |inc|
    if (event.timestamp - inc.last_seen).abs <= EventService::GROUPING_WINDOW.minutes
      matching = inc
      break
    end
  end

  if matching
    matching.add_event(event) if matching.respond_to?(:add_event)
    matching.reload
  else
    incident = Incident.new(
      fingerprint: event.fingerprint,
      source: event.source,
      environment: event.environment,
      severity: event.severity,
      severity_priority: event.severity_priority,
      first_seen: event.timestamp,
      last_seen: event.timestamp,
      event_count: 1
    )
    incident.save!
    event.update!(incident_id: incident.id)
    incident
  end
end

# Test data cleanup
def clear_data
  Event.delete_all
  Incident.delete_all
  Comment.delete_all
  SuppressionRule.delete_all
  User.delete_all
end

puts "=== OpsLens Test Suite ==="
puts "Database: #{ActiveRecord::Base.connection.spec_config.database}"
puts "Tables: #{ActiveRecord::Base.connection.tables.sort.join(', ')}"
puts

# Create default test users first
AdminUser ||= User.create!(email: 'admin@ops.local', password: 'Admin123!', name: 'Admin User', role: 'admin')
ResponderUser ||= User.create!(email: 'responder@ops.local', password: 'Responder123!', name: 'Responder User', role: 'responder')

puts "Users ready: Admin=#{AdminUser.email}, Responder=#{ResponderUser.email}"
puts

# Run each group of tests
puts "Running tests... "
puts
