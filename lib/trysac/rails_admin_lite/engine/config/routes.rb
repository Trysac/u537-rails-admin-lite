# frozen_string_literal: true

# Routes of the mountable engine. Rails loads this file through the engine's routes reloader; a `draw` inline in
# engine.rb is cleared by that reloader during initialize!, which left the engine with no routes.
Trysac::RailsAdminLite::Engine.routes.draw do
  ctl = "trysac/rails_admin_lite/resources"
  get "/:resource", to: "#{ctl}#index"
  post "/:resource", to: "#{ctl}#create"
  get "/:resource/new", to: "#{ctl}#new"
  get "/:resource/:id", to: "#{ctl}#show"
  get "/:resource/:id/edit", to: "#{ctl}#edit"
  patch "/:resource/:id", to: "#{ctl}#update"
  put "/:resource/:id", to: "#{ctl}#update"
  delete "/:resource/:id", to: "#{ctl}#destroy"
end
