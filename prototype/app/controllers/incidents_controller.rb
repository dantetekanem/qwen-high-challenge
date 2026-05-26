class IncidentsController < ApplicationController
  # Dashboard view
  def index
    @incidents = Incident.filtered_by(params)
      .sort_by_severity(params[:sort].to_s)
      .where(status: [nil, 'open', 'acknowledged'])
      .page(params[:page] || 1).per(30)

    if request.headers['X-Requested-With'] == 'XMLHttpRequest'
      render partial: 'incidents/incidents_list', locals: { incidents: @incidents }
    end
  end

  # Incident detail view
  def show
    @incident = Incident.find(params[:id])
    @events = @incident.events.order(timestamp: :asc)
    @comments = @incident.comments.order(created_at: :desc)
    @probable_cause = @incident.probable_root_cause
    @can_transition = params[:new_status].presence
    @new_status = @can_transition ? params[:new_status] : nil
  end

  # API: change status
  def update_status
    @incident = Incident.find(params[:id])
    new_status = params[:status]
    user = params[:auth_user] || current_user

    if @incident.can_transition_to?(new_status)
      @incident.transition_to(new_status)
      render json: { incident: @incident.as_json }, status: :ok
    else
      render json: { error: "Cannot transition from #{@incident.status} to #{new_status}" }, status: :unprocessable_entity
    end
  end

  # API: add comment
  def add_comment
    @incident = Incident.find(params[:id])
    content = params[:content] || params.dig(:comment, :content)
    user = params[:auth_user] || current_user

    if content.blank?
      return render json: { error: 'Content is required' }, status: :unprocessable_entity
    end

    comment = @incident.comments.create!(
      content: content,
      user_id: user&.id
    )

    render json: { comment: comment.as_json }, status: :created
  end

  # Export filtered incidents
  def export
    incidents = Incident.filtered_by(params)

    format = params[:format] || 'json'
    filename = "incidents_#{Time.current.strftime('%Y%m%d_%H%M%S')}.#{format}"

    respond_to do |f|
      f.json { send_data incidents.as_json, filename: "#{filename}.json", type: 'application/json' }
      f.csv { send_data export_csv(incidents), filename: "#{filename}.csv", type: 'text/csv' }
    end
  end

  private

  def export_csv(incidents)
    require 'csv'
    CSV.generate(headers: true) do |csv|
      csv << ['ID', 'Fingerprint', 'Source', 'Environment', 'Severity', 'Status', 'First Seen', 'Last Seen', 'Event Count', 'Assigned To']
      incidents.each do |i|
        csv << [
          i.id,
          i.fingerprint,
          i.source,
          i.environment,
          i.severity,
          i.status,
          i.first_seen&.iso8601,
          i.last_seen&.iso8601,
          i.event_count,
          i.assigned_to&.name || i.assigned_to&.email || '-'
        ]
      end
    end
  end
end
