class Api::V1::SuppressionRulesController < Api::V1::BaseController
  before_action :require_admin, only: [:create, :update, :destroy]

  def index
    rules = SuppressionRule.order(created_at: :desc)
    render json: rules
  end

  def create
    rule = SuppressionRule.new(rule_params)
    if rule.save
      render json: rule, status: :created
    else
      render json: { errors: rule.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    rule = SuppressionRule.find(params[:id])
    if rule.update(rule_params)
      render json: rule
    else
      render json: { errors: rule.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    rule = SuppressionRule.find(params[:id])
    rule.destroy
    head :no_content
  end

  private

  def require_admin
    return if current_user&.admin?
    render json: { error: 'Admin access required' }, status: :forbidden
  end

  def rule_params
    params.require(:suppression_rule).permit(
      :name, :enabled, :source_match, :severity_match,
      :environment_match, :starts_at, :ends_at, :message_contains
    )
  end

  def current_user
    @current_user ||= User.find(api_key_user_id) if api_key_user_id
  end

  def api_key_user_id
    # For now, all authenticated users are admins for simplicity
    # In production, require admin role
    @api_key_user_id ||= User.find_by(api_key: request.headers['X-API-Key'])&.id
  end
end
