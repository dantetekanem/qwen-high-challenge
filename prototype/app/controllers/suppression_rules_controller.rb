class SuppressionRulesController < ApplicationController
  before_action :require_admin, only: [:new, :create, :update, :destroy, :toggle]

  def index
    @rules = SuppressionRule.order(created_at: :desc)
  end

  def new
    @rule = SuppressionRule.new
  end

  def create
    @rule = SuppressionRule.new(rule_params)
    if @rule.save
      redirect_to suppression_rules_path, notice: "Rule '#{rule_params[:name]}' created"
    else
      render :new
    end
  end

  def update
    @rule = SuppressionRule.find(params[:id])
    if @rule.update(rule_params)
      redirect_to suppression_rules_path, notice: "Rule '#{rule_params[:name]}' updated"
    else
      render :edit
    end
  end

  def destroy
    @rule = SuppressionRule.find(params[:id])
    @rule.destroy
    redirect_to suppression_rules_path, notice: "Rule deleted"
  end

  def toggle
    @rule = SuppressionRule.find(params[:id])
    @rule.update(enabled: !@rule.enabled)
    redirect_to suppression_rules_path, notice: "Rule #{ @rule.enabled ? 'enabled' : 'disabled' }"
  end

  private

  def rule_params
    params.require(:suppression_rule).permit(
      :name, :enabled, :source_match, :severity_match,
      :environment_match, :starts_at, :ends_at, :message_contains
    )
  end
end
