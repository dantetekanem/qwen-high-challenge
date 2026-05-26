class ApplicationController < ActionController::Base
  before_action :authenticate_user!
  before_action :set_current_user

  protect_from_forgery with: :exception

  helper_method :current_user, :admin?, :responder?

  private

  def authenticate_user!
    return if session[:user_id]
    if request.format.json?
      render json: { error: 'Unauthorized' }, status: :unauthorized
    else
      redirect_to login_path, alert: 'Please log in first'
    end
  end

  def current_user
    @current_user ||= User.find(session[:user_id]) if session[:user_id]
  end

  def set_current_user
    Incident.instance_variable_set(:@current_user, current_user)
  end

  def admin?
    current_user&.admin? == true
  end

  def responder?
    current_user&.responder? == true
  end

  def require_admin
    unless admin?
      redirect_to dashboard_path, alert: 'Admin access required'
      false
    end
  end

  def require_responder
    unless current_user
      redirect_to login_path, alert: 'Please log in'
      false
    end
  end
end
