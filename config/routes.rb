Rails.application.routes.draw do
  resources :goals
  get '/finances', to: 'finances#show', as: :finances
  resources :financial_accounts
  resources :financial_transactions, path: 'transactions'
  resources :transaction_categories, except: [:show, :new]
  resources :workouts
  resources :exercises, except: [:show, :new]
  resources :notes
  resources :folders, :categories, except: [:show, :new]
  get "/search", to: "notes#search", as: :search
  root "home#index"
  get "/api/health", to: "home#health"
  get "/signup", to: "registrations#new", as: :signup
  post "/signup", to: "registrations#create"
  get "/login", to: "sessions#new", as: :login
  post "/login", to: "sessions#create"
  delete "/logout", to: "sessions#destroy", as: :logout
  get "/dashboard", to: "dashboard#show", as: :dashboard
end
