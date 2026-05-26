class Api::V1::IncidentsController < Api::V1::BaseController
  def index
    incidents = Incident.filtered_by(params)
      .sort_by_severity(params[:sort].to_s)
      .page(params[:page]&.to_i || 1)
      .per(params[:per]&.to_i || 50)

    render json: {
      incidents: incidents.as_json,
      meta: {
        total: incidents.total_count,
        page: params[:page].to_i,
        per_page: params[:per].to_i
      }
    }
  end

  def show
    @incident = Incident.find(params[:id])
    render json: {
      incident: @incident.as_json,
      timeline: @incident.timeline,
      probable_root_cause: @incident.probable_root_cause&.as_json
    }
  end

  def update_status
    @incident = Incident.find(params[:id])
    new_status = params[:status]

    if @incident.can_transition_to?(new_status)
      @incident.transition_to(new_status)
      render json: { incident: @incident.as_json }, status: :ok
    else
      render json: { error: "Cannot transition from #{@incident.status} to #{new_status}" }, status: :unprocessable_entity
    end
  end

  def add_comment
    @incident = Incident.find(params[:id])
    content = params.dig(:comment, :content) || params[:content]

    if content.blank?
      return render json: { error: 'Content is required' }, status: :unprocessable_entity
    end

    comment = @incident.comments.create!(
      content: content,
      user_id: api_user&.id
    )
    render json: { comment: comment.as_json }, status: :created
  end

  helper_method :api_user

  def current_user
    api_user
  end
end
