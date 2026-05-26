class EventsController < ApplicationController
  before_action :require_responder

  # Dashboard page
  def index
    @events = Event.recent.includes(:incident).page(params[:page] || 1).per(50)
  end

  # API endpoint for single event ingestion
  def create
    event_params = params[:event] || params
    result = EventService.process_event(event_params, user: current_user)

    if result[:error]
      render json: { error: result[:error], details: result[:errors]&.messages }, status: :unprocessable_entity
    elsif result[:suppressed]
      render json: { suppressed: true, message: 'Event suppressed by rule', event_id: result[:event]&.id }
    else
      render json: {
        event: result[:event]&.as_json,
        incident: result[:incident]&.as_json,
        message: 'Event ingested and incident created/updated'
      }, status: :created
    end
  end

  # API endpoint for batch event ingestion
  def batch_create
    events_array = request.body.read
    params_array = JSON.parse(events_array)
    unless params_array.is_a?(Array)
      render json: { error: 'Expected array of events' }, status: :unprocessable_entity
      return
    end

    result = EventService.import_batch(params_array)

    render json: result, status: :created
  end

  # Page for importing from file
  def import_page
    render layout: 'application'
  end

  def import
    if params[:file].nil? || params[:file].size > 50.megabytes
      flash.now[:alert] = 'Please upload a file under 50MB'
      return render :import_page
    end

    file = params[:file]
    Tempfile.create(['events', '.jsonl']) do |tmp|
      tmp.binmode
      tmp.write(file.read)
      tmp.flush
      result = EventService.import_from_file(tmp.path)
      flash[:notice] = "Processed: #{result[:total]} total, #{result[:created]} incidents, " \
                       "#{result[:suppressed]} suppressed, #{result[:errors].size} errors"
      render :import_page
    end
  rescue => e
    flash.now[:alert] = "Import failed: #{e.message}"
    render :import_page
  end
end
