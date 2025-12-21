Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  post "recon", to: "recon#create"
  root "dashboard#index"
end
