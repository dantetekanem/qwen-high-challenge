class Api::V1::BaseController < ActionController::API
  before_action :authenticate_api!

  private

  def authenticate_api!
    api_key = request.headers['X-API-Key'] || request.headers['Authorization']&.gsub('Bearer ', '')

    unless api_key
      render json: { error: 'Unauthorized' }, status: :unauthorized and return
    end

    @api_user = User.find_by(api_key: api_key)
    unless @api_user
      render json: { error: 'Invalid API key' }, status: :unauthorized and return
    end
  end

  helper_method :api_user

  def current_user
    @api_user
  end

  def require_admin
    return if api_user&.admin?
    render json: { error: 'Admin access required' }, status: :forbidden
  end
end
