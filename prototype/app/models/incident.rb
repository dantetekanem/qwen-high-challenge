class Incident < ApplicationRecord
  SEVERITIES = %w[critical error warning info].freeze
  STATUSES   = %w[open acknowledged resolved].freeze

  SEVERITY_PRIORITY = { critical: 4, error: 3, warning: 2, info: 1 }.freeze

  validates :incident_key, presence: true, uniqueness: true
  validates :status, inclusion: { in: STATUSES }
  validates :severity, inclusion: { in: SEVERITIES }
  validates :severity_priority, presence: true

  before_validation :generate_incident_key, on: :create
  before_create :initialize_status

  scope :filtered_by, ->(params) {
    q = all
    q = q.where(status: params[:status])            if params[:status].present?
    q = q.where(source: params[:source])             if params[:source].present?
    q = q.where(environment: params[:environment])   if params[:environment].present?
    q = q.where(fingerprint: params[:fingerprint])   if params[:fingerprint].present?
    q = q.where(severity: params[:severity])         if params[:severity].present?
    q = q.where(assigned_to_id: params[:assignee])   if params[:assignee].present?
    if params[:start_time] && params[:end_time]
      q = q.where(timestamp: params[:start_time]..params[:end_time])
    end
    q
  }

  scope :unresolved, -> { where(status: %w[open acknowledged]) }

  def self.by_severity(params_severity)
    case params_severity.to_s
    when 'critical'
      all.where(severity: 'critical')
    when 'error'
      all.where(severity_priority: [4, 3])
    when 'warning'
      all.where(severity_priority: (1..3))
    else
      all
    end
  end

  scope :sort_by_severity, ->(field) {
    case field.to_s
    when 'severity'
      where(severity_priority: 1..4).order(severity_priority: :asc, last_seen: :asc)
    when 'event_count'
      order(event_count: :desc)
    else
      order(last_seen: :desc)
    end
  }

  has_many :events,  -> { order(timestamp: :asc) }, dependent: :nullify
  has_many :comments, dependent: :destroy
  belongs_to :assigned_to, class_name: 'User', optional: true

  def severity_priority_for(sev)
    SEVERITY_PRIORITY.fetch(sev.to_sym, 0)
  end

  # Recompute severity from events
  def recompute_severity!
    max_priority = events.maximum(:severity_priority)
    return severity if max_priority.nil?
    
    priority_to_severity = [nil, 'info', 'warning', 'error', 'critical']
    new_sev = priority_to_severity[max_priority] || severity
    self.event_count = events.count
    save!(validate: false)
  end

  # Add a previously-ingested event to this incident
  def add_event(event)
    event.update!(incident_id: id)
    self.last_seen = [event.timestamp, last_seen || Time.current].max
    recompute_severity!
  end

  RESOLUTION_MAP = {
    'open'         => %w[acknowledged],
    'acknowledged' => %w[resolved open],
    'resolved'     => %w[open]
  }.freeze

  def can_transition_to?(target)
    RESOLUTION_MAP.fetch(status, []).include?(target.to_s)
  end

  def transition_to(target)
    return false unless can_transition_to?(target)
    old = status
    update!(status: target)
    comments.create!(
      content: "Status changed from #{old} to #{target}"
    )
  end

  def timeline
    results = [
      *events.order(timestamp: :asc).map { |e|
        h = e.as_json
        h.except!('incident_id')
        { type: 'event', timestamp: e.timestamp, data: h }
      },
      *comments.order(created_at: :asc).map { |c|
        { type: 'status_change', timestamp: c.created_at, data: { comment: c.content, user: c.user&.name } }
      }
    ]
    results.sort_by { |r| r[:timestamp].to_i }
  end

  def probable_root_cause
    # Earliest critical, then error, then warning
    e = events.where(severity: 'critical').order(timestamp: :asc).first
    return e if e
    e = events.where(severity: 'error').order(timestamp: :asc).first
    return e if e
    events.order(timestamp: :asc).first
  end

  private

  def generate_incident_key
    self.incident_key ||= [fingerprint, source, environment].compact.join('|')
  end

  def initialize_status
    self.status  ||= 'open'
    self.first_seen ||= first_seen || timestamp || Time.current
  end
end
