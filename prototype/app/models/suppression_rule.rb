class SuppressionRule < ApplicationRecord
  # JSON columns auto-serialize as Ruby objects in Rails 8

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
    start_h = start_time.to_i
    end_h = end_time.to_i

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
    @start_time ||= (starts_at.to_s.split(':')[0] || '0').to_i
  end

  def end_time
    @end_time ||= (ends_at.to_s.split(':')[0] || '0').to_i
  end
end
