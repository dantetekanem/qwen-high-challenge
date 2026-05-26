Rails.application.routes.draw do
  root 'dashboards#index'

  # Auth
  get  'login',  to: 'sessions#new',   as: 'login'
  post 'login',  to: 'sessions#create'
  get  'logout', to: 'sessions#destroy', as: 'logout'
  get  'register', to: 'users#register', as: 'register'
  post 'register', to: 'users#register_create', as: 'register_create'

  # Users (admin)
  resources :users, only: [:index, :new, :create, :destroy]

  # Dashboard
  get 'dashboard', to: redirect('/')

  # Incidents
  get 'incidents/export', to: 'incidents#export', as: 'incidents_export'
  resources :incidents, only: [:index, :show] do
    collection do
      post 'update_status', to: 'incidents#update_status', as: 'update_status'
      post 'add_comment', to: 'incidents#add_comment', as: 'add_comment'
    end
  end

  # Suppression Rules
  resources :suppression_rules, only: [:index, :new, :create, :update, :destroy] do
    member do
      patch :toggle
    end
  end

  # Events (API)
  namespace :api do
    namespace :v1 do
      post 'events', to: 'events#create', as: 'events'
      post 'events/batch', to: 'events#batch_create', as: 'events_batch'
      post 'events/import', to: 'events#import', as: 'events_import'
      
      get 'incidents', to: 'incidents#index', as: 'incidents'
      get 'incidents/:id', to: 'incidents#show', as: 'incident'
      patch 'incidents/:id/status', to: 'incidents#update_status', as: 'incident_status'
      post 'incidents/:id/comments', to: 'incidents#add_comment', as: 'incident_comments'
      
      get 'suppression_rules', to: 'suppression_rules#index', as: 'suppression_rules'
      post 'suppression_rules', to: 'suppression_rules#create', as: 'suppression_rules_create'
      patch 'suppression_rules/:id', to: 'suppression_rules#update', as: 'suppression_rule'
      delete 'suppression_rules/:id', to: 'suppression_rules#destroy', as: 'suppression_rule_destroy'
    end
  end

  # Events (web)
  get 'events/import', to: 'events#import_page', as: 'events_import'
  post 'events/import', to: 'events#import'
end
