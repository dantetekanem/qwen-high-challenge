class EventService
  GROUPING_WINDOW = 60 # minutes

  def self.process_event(params, user: nil)
    event = Event.from_params(params)
    return { error: 'Invalid event', errors: event.errors.to_h } unless event.valid?

    return { info: 'Severity info - no incident created', event: event } if event.severity == 'info'

    suppressed = check_suppression(event)
    return { suppressed: true, event: event } if suppressed

    incident = group_into_incident(event)
    incident&.recompute_severity! rescue nil

    { event: event, incident: incident, created: true }
  end

  def self.check_suppression(event)
    SuppressionRule.where(enabled: true).any? { |rule| rule.matches?(event) }
  end

  def self.group_into_incident(event)
    key_params = { fingerprint: event.fingerprint }
    key_params[:source] = event.source
    key_params[:environment] = event.environment

    unresolved = Incident.unresolved.where(key_params).order(last_seen: :desc)
    matching = nil

    unresolved.each do |inc|
      if (event.timestamp - inc.last_seen).abs <= GROUPING_WINDOW.minutes
        matching = inc
        break
      end
    end

    if matching
      matching.add_event(event)
      matching.reload
    else
      incident = Incident.create!(
        fingerprint: event.fingerprint,
        source: event.source,
        environment: event.environment,
        severity: event.severity,
        severity_priority: event.severity_priority,
        first_seen: event.timestamp,
        last_seen: event.timestamp,
        event_count: 1
      )
      event.update!(incident_id: incident.id)
      incident
    end
  end

  def self.import_batch(params_array, options = {})
    progress_callback = options[:progress] || ->(_i, _total, _result) {}
    results = { total: params_array.size, created: 0, suppressed: 0, errors: [], incidents_created: 0, incidents_updated: 0 }

    params_array.each_with_index do |params, i|
      begin
        result = process_event(params)
        progress_callback.call(i + 1, params_array.size, result)

        case result
        when Hash
          if result[:suppressed]
            results[:suppressed] += 1
          elsif result[:incident]&.persisted?
            results[:incidents_updated] += 1
          end
        end
      rescue => e
        results[:errors] << { index: i, error: e.message }
      end
    end

    results
  end

  def self.import_from_file(filepath, options = {})
    params = []
    File.open(filepath) do |f|
      f.each_line do |line|
        next if line.strip.empty?
        begin
          params << JSON.parse(line)
        rescue JSON::ParserError
          # Skip malformed lines
        end
      end
    end
    import_batch(params, options)
  end
end
