class UsersController < ApplicationController
  before_action :require_admin, only: [:new, :create, :destroy]

  def index
    @users = User.all
  end

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)
    if @user.save
      redirect_to users_path, notice: "User created: #{@user.email} (#{@user.role})"
    else
      render :new
    end
  end

  def destroy
    user = User.find(params[:id])
    if user.destroy
      redirect_to users_path, notice: "Deleted user #{user.email}"
    else
      flash.now[:alert] = 'Could not delete'
      redirect_to users_path
    end
  end

  def register
    @user = User.new
  end

  def register_create
    @user = User.new(user_params)
    if @user.save
      session[:user_id] = @user.id
      redirect_to dashboard_path, notice: "Registered successfully!"
    else
      render :register
    end
  end

  private

  def user_params
    params.require(:user).permit(:email, :password, :password_confirmation, :name, :role)
  end
end
