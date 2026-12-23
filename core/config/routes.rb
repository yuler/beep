Rails.application.routes.draw do
  root "landings#show"

  resource :landing
  resources :home
  get  "email_channel_unsubscribes/:token", to: "email_channel_unsubscribes#show", as: :email_channel_unsubscribe
  post "email_channel_unsubscribes/:token", to: "email_channel_unsubscribes#create"

  resource :session do
    scope module: :sessions do
      # resources :transfers
      resource :magic_link
    end
  end

  namespace :my do
    resources :accounts
  end

  scope module: :account, as: :account do
    resources :users

    resources :invitations, param: :token, only: %i[ index new create show ] do
      resource :acceptance, only: %i[ create ], controller: "invitation_acceptances"
      resource :decline, only: %i[ create ], controller: "invitation_declines"
    end

    get  "join/:code", to: "join#show", as: :join
    post "join/:code", to: "join#create"
    resource :join_code, only: %i[ edit update destroy ]

    resource :settings, only: %i[ show update ]
    resource :payment
    # TODO: implement subscription operations later
    resource :subscription do
      # scope module: :subscriptions do
      #   resource :upgrade, only: :create
      #   resource :downgrade, only: :create
      # end
    end
    # resources :charges # billings?
  end

  namespace :webhooks do
    resource :creem
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  namespace :api do
    namespace :v1, defaults: { format: :json } do
      resource :session, only: %i[ create destroy ] do
        scope module: :sessions do
          resource :magic_link, only: :create
        end
      end
      get "me", to: "me#show"
      put "me/last_account", to: "me#update_last_account"

      namespace :my do
        resources :access_tokens, only: %i[ index create destroy ]
      end

      namespace :cli do
        resources :authorizations, param: :user_code, only: %i[ create show update destroy ]
        namespace :authorizations do
          resource :token, only: :create
        end
      end

      resource :web_push, only: :show, controller: "web_push"
      resources :push_subscriptions, only: %i[ index create destroy ] do
        scope module: :push_subscriptions do
          resource :test, only: %i[ create ]
        end
      end

      resource :settings, only: %i[ show update ]
      resource :dashboard, only: :show, controller: "dashboard"

      # Declared before `resources :channels` so fixed paths like /channels/ios/test
      # win over /channels/:channel_id/test.
      namespace :channels do
        namespace :cli do
          resource :inbox, only: %i[ show ]
          resource :connection, only: %i[ destroy ]
          resources :deliveries, only: [] do
            scope module: :deliveries do
              resource :ack, only: :create
            end
          end
          resources :authorizations, param: :user_code, only: %i[ create show update destroy ]
          namespace :authorizations do
            resource :token, only: :create
          end
        end
        namespace :ios do
          resources :mutes, only: %i[ index update destroy ]
          resource :inbox, only: %i[ show ]
          resource :connection, only: %i[ destroy ]
          resource :me, only: %i[ show ], controller: "mes"
          resource :device_token, only: %i[ create ]
          resource :test, only: %i[ create ]
          resources :authorizations, param: :user_code, only: %i[ create show update destroy ]
          namespace :authorizations do
            resource :token, only: :create
          end
        end
      end
      resources :channels, only: %i[ index create destroy ] do
        scope module: :channels do
          resource :test, only: %i[ create ]
        end
      end

      # Beep
      resources :beep_proposals, only: :create
      resource :beep_preview, only: :create
      resources :beeps, only: %i[ index show create update destroy ] do
        scope module: :beeps do
          collection do
            resource :stats, only: :show, as: :beeps_stats
          end
          resource :pause, only: %i[ create destroy ]
          resources :runs, only: %i[ index create ]
        end
      end

      # Beeper
      resources :beeper_apps, only: %i[ index show ] do
        scope module: :beeper_apps do
          namespace :heartbeat do
            resources :pings, param: :token, only: :create
          end
        end
      end
      resources :beepers, only: %i[ index show create update destroy ] do
        scope module: :beepers do
          resource :pause, only: %i[ create destroy ]
          resources :runs, only: %i[ index create ]
        end
      end

      namespace :runners do
        resources :authorizations, param: :user_code, only: %i[ create show update destroy ]
        namespace :authorizations do
          resource :token, only: :create
        end
      end

      resources :runners, only: %i[ index show create update destroy ] do
        scope module: :runners do
          resource :token, only: %i[ create ]
          resources :jobs do
            scope module: :jobs do
              resource :pause, only: %i[ create destroy ]
            end
            resources :runs, only: %i[ index show create destroy ] do
              collection do
                scope module: :runs do
                  resource :history, only: :destroy
                end
              end
            end
          end
        end
      end

      namespace :runner do
        resource :connection, only: %i[ destroy ]
        resource :ping, only: %i[ create ]
        resources :jobs, only: %i[ index create destroy ]
        namespace :jobs do
          resource :push, only: %i[ create ]
        end
        resources :runs, only: %i[ create ] do
          scope module: :runs do
            resources :logs, only: %i[ create ]
            resource :result, only: %i[ create ]
          end
        end
      end

      namespace :admin do
        resource :stats, only: :show
        resource :jobs, only: :show
      end

      namespace :dev do
        resources :letters, only: %i[ index destroy ] do
          delete :clear, on: :collection
        end
      end

      namespace :test do
        get :public,  to: "public#show"
        get :private, to: "private#show"
      end
    end
  end


  # Dashboard Engines
  namespace :admin do
    mount MissionControl::Jobs::Engine, at: "/jobs"
    resource :stats
  end
  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?
  mount RailsStudio::Engine => "/rails_studio" if Rails.env.development?

  # Hotwire Spark live-reloading (dev only)
  if defined?(Hotwire::Spark) && Rails.env.development?
    mount Hotwire::Spark.cable_server => Hotwire::Spark.cable_server_path, internal: true, anchor: true
  end
end
