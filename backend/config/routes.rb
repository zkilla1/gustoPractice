Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  # GraphQL: reads + time-off workflow (used by the React app and the MCP server)
  post "/graphql", to: "graphql#execute"

  # REST: employee management and payroll runs
  namespace :api do
    resources :employees, only: %i[index show create update]
    resources :pay_runs, only: %i[index show create]
    resources :time_off_requests, only: %i[index create] do
      member do
        post :approve
        post :deny
      end
    end
  end
end
