Rails.application.routes.draw do
  # ログイン・ログアウト（Rails 8 の認証ジェネレーター）
  resource :session, only: %i[ new create destroy ]
  # パスワード再設定は MVP の対象外。ジェネレーターが作ったまま残し、画面からはリンクしない
  resources :passwords, param: :token

  # ユーザー登録
  resource :registration, only: %i[ new create ]

  # 仮のホーム（④ 収入の内訳を作るときに差し替える）
  get "home", to: "home#index"

  # 利用規約・プライバシーポリシー
  get "terms", to: "static_pages#terms"

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "static_pages#top"
end
