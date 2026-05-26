class Event < ApplicationRecord
  SEVERITIES     = %w[info warning error critical].freeze
  ENVIRONMENTS   = %w[development staging production].freeze
  SEVERITY_PRIORITY = { critical: 4, error: 3, warning: 2, info: 1 }.freeze

  validates :timestamp, :source, :severity, :environment, :message, presence: true
  validates :fingerprint, presence: true
  validates :severity, inclusion: { in: SEVERITIES }
  validates :environment, inclusion: { in: ENVIRONMENTS }

  # metadata is a JSON column - Rails 8 serializes automatically

  scope :recent, -> { order(timestamp: :desc) }
  scope :by_source, ->(src) { where(source: src) if src.present? }
  scope :by_severity, ->(sev) { where(severity: sev) if sev.present? }
  scope :by_environment, ->(env) { where(environment: env) if env.present? }
  scope :by_fingerprint, ->(fp) { where(fingerprint: fp) if fp.present? }
  scope :filtered_in_window, ->(start, stop) { where(timestamp: start..stop) if start && stop }

  belongs_to :incident, optional: true

  before_save :set_severity_priority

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

  def validate_ingestion
    errors.clear
    errors.add(:severity, "must be one of #{SEVERITIES.join(", ")}") unless SEVERITIES.include?(severity)
    errors.add(:environment, "must be one of #{ENVIRONMENTS.join(", ")}") unless ENVIRONMENTS.include?(environment)
    errors.add(:source, 'is required') if source.blank?
    errors.add(:fingerprint, 'is required') if fingerprint.blank?
    errors
  end

  private

  def set_severity_priority
    self.severity_priority = SEVERITY_PRIORITY.fetch(severity.to_sym, 0)
  end
end
