class Api::V1::EventsController < Api::V1::BaseController
  def create
    event_params = params[:event] || params
    result = EventService.process_event(event_params)

    if result[:error]
      render json: { error: result[:error], details: result[:errors] }, status: :unprocessable_entity
    elsif result[:suppressed]
      render json: { suppressed: true, message: 'Event suppressed by rule' }, status: :ok
    else
      render json: {
        event: result[:event]&.as_json,
        incident: result[:incident]&.as_json,
        message: 'Event ingested and incident created/updated'
      }, status: :created
    end
  end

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
end
