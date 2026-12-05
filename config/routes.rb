require 'sidekiq/web'

Rails.application.routes.draw do
  Sidekiq::Web.use Rack::Auth::Basic do |username, password|
    # Very simple auth
    username == ENV["SIDEKIQ_USERNAME"] && password == ENV["SIDEKIQ_PASSWORD"]
  end

  mount Sidekiq::Web => '/sidekiq'

  resources :recordings, only: [:index, :show] do
    resources :process_recordings, only: [:create]
  end

  resources :podcasts

  resources :scheduled_shows do
    collection do
      get 'next'
      get 'current'
    end
  end
  get "/schedule", to: "scheduled_shows#index", as: :schedule

  resources :stats, only: [:index]
  resources :listens, only: [:index]

  resources :radios, only: [:index, :update] do
    member do
      get 'next'
    end
    collection do
      post 'queue_current_show'
    end
  end

  resources :playlists, only: [:show, :index, :create, :update, :destroy]

  resources :djs

  devise_for :users, skip: 'registrations', controllers: {
    sessions: "sessions",
    omniauth_callbacks: "users/omniauth_callbacks",
    passwords: "passwords"
  }

  devise_scope :user do
    post '/dj_login' => 'dj_sessions#create'
  end

  resources :anniversary_slots do
    collection do
      post "sign_up"
    end
  end

  as :user do
    get "/login" => "sessions#new"
    post "/login" => "sessions#create"
    delete "/logout" => "sessions#destroy"
    get 'users/edit' => 'registrations#edit', :as => 'edit_user_registration'
    put 'users' => 'registrations#update', :as => 'user_registration'
  end

  get 'admin', to: 'admin#index', as: 'admin'
  get 'admin/:id/sign_in', to: 'admin#sign_in_as', as: 'admin_sign_in_as'
  get 'admin/:id/radios', to: 'admin#radios', as: 'admin_radios'
  post 'admin/radios/:id/restart', to: 'admin#restart_radio', as: 'admin_restart_radio'
  post 'admin/radios/:id/disable', to: 'admin#disable_radio', as: 'admin_disable_radio'

  resources :tracks do
    member do
      get :embed
    end
    resources :mixcloud_uploads, only: [:create]
    resources :soundcloud_uploads, only: [:create]
  end
  resources :labels, only: [:create, :index, :show]
  resources :uploader_signature, only: [:index]
  resources :playlist_tracks, only: [:create, :edit, :update, :destroy]

  get '/help' => 'help#index', :id => "help_index"
  get '/broadcasting_help' => 'help#broadcasting', :id => "broadcasting_help"

  resources :embeds, only: [:index] do
    collection do
      get 'player'
    end
  end

  resources :social_identities

  get '/next' => 'application#next'

  get "/vj" => "vj#index"
  patch "/vj" => "vj#update"
  get "/vj/enabled" => "vj#enabled"

  resources :anniversary_slots, only: [:create, :index, :destroy]
  post '/metadata' => "metadata#create"
  post '/publish_metadata' => "publish_metadata#create"
  post '/live_notification' => "live_notification#create"
  post '/donation_link' => "donation_link#create"
  post '/skip_track' => "skip_track#create"
  post '/on_disconnect' => 'on_disconnect#create'

  resources :host_applications, only: [:create, :index] do
    resources :approvals, only: [:create]
  end

  resources :current_user, only: [:index, :update]
  get "/users/current_user" => "current_user#index"
  put "/users/current_user" => "current_user#update"
  patch "/users/current_user" => "current_user#update"
  resources :profile, only: [:index, :create]

  resources :blog_posts, only: [:index, :create, :show, :update]
  resources :blog_post_bodies, only: [:create, :update]
  resources :blog_post_images, only: [:create]
  resources :liquidsoap_requests, only: [:index]

  resources :chat_bans, only: [:index, :create] do
    delete :index, on: :collection, action: :destroy
  end

  # meant only for consumption by datafruits frontend app
  # keep the api up while we migrate to datastar
  namespace :api do
    namespace :admin do
      resources :user_signups, only: [:index]
    end

    resources :my_shows, only: [:index, :create, :update, :destroy, :show] do
      resources :episodes, only: [:update, :destroy], controller: 'my_shows/episodes'
    end
    resources :show_series, only: [:index, :show] do
      resources :episodes, only: [:index, :show], controller: 'show_series/episodes'
    end
    resources :posts, only: [:create]
    resources :forum_threads, only: [:index, :show, :create]
    resources :fruit_summons, only: [:create]
    resources :fruit_ticket_gifts, only: [:create]

    resources :archives, only: [:index]
    resources :blog_posts, only: [:show, :index]
    resources :tracks, only: [:show, :index, :create]
    resources :djs, id: /[A-Za-z0-9_\.]+?/, only: [:show, :index] do
      resources :tracks, only: [:index], controller: 'djs/tracks'
      resources :episodes, only: [:index], controller: 'djs/episodes'
    end
    resources :listeners, only: [:create] do
      collection do
        get 'validate_email'
        get 'validate_username'
      end
    end
    resources :microtexts, only: [:create, :index]
    resources :schedule, only: [:index]
    resources :wiki_pages, only: [:create, :destroy, :show, :index, :update]
    resources :scheduled_shows, only: [:show, :index]
    resources :track_favorites, only: [:create, :destroy]
    resources :scheduled_show_favorites, only: [:create, :destroy]
    resources :notifications, only: [:index]
    resources :shrimpos, only: [:index, :show, :create, :update] do
      resources :end_shrimpos, only: [:create], controller: 'shrimpos/end_shrimpos'
      resources :shrimpo_entries, only: [:create, :show], controller: 'shrimpos/shrimpo_entries' do
        resources :shrimpo_votes, only: [:create], controller: 'shrimpos/shrimpo_entries/votes'
        resources :voting_categories, only: [:create], controller: 'shrimpos/shrimpo_entries/voting_categories'
      end

    end
    resources :labels, only: [:create, :index, :show]

    resources :treasure_chests, only: [:create]
    resources :custom_emojis, only: [:index, :create]
    resources :user_emojis, only: [:create]
  end

  resources :patreon_webhooks, only: [:create]

  post "/setup" => "setup#create"
  get "/setup/allowed" => "setup#allowed"

  get '/performance_tests', to: 'performance_tests#index'

  post '/rails/active_storage/direct_uploads' => 'direct_uploads#create'

  # new routes for server rendered datastar
  resources :listeners, only: [:create] do
    collection do
      get 'validate_email'
      get 'validate_username'
    end
  end
  get '/chat' => 'chat#index'
  post '/chat/join', to: 'chat#join', as: :join_chat
  resources :chat_messages, only: [:index, :create]
  get '/about' => 'about#index'
  resources :shrimpos
  get '/support' => 'support#index'
  get "/sign_up" => "listeners#new"
  resources :shows, only: [:index, :show] do
    resources :episodes, only: [:show] do
      resources :comments, only: [:create], controller: 'episode_comments'
    end
  end
  get "/podcasts" => "podcasts#index"
  get "/timetable" => "timetable#index"
  resources :dj_inqueries, only: [:index, :create]
  get "/dj-inquiry" => "dj_inquiry#index"
  resources :forum_threads, path: "forum", only: [:index, :show, :create] do
    resources :posts, only: [:create]
  end
  resources :wiki_pages, path: "wiki", only: [:index, :show, :new, :create, :edit, :update] do
    member do
      get :history
    end
    collection do
      post :preview
    end
  end

  resources :streams, path: "streams", only: [:show]

  root 'landing#index'
end
