Rails.application.routes.draw do
  # ログイン・ログアウト（Rails 8 の認証ジェネレーター）
  resource :session, only: %i[ new create destroy ]
  # パスワード再設定は MVP の対象外。ジェネレーターが作ったまま残し、画面からはリンクしない
  resources :passwords, param: :token

  # ユーザー登録
  resource :registration, only: %i[ new create ]

  # ④ 不動産所得の収入の内訳（ログイン後のホーム）。年は ?year=2025 で指定する
  resource :income_breakdown, only: :show

  # ⑨ 物件・部屋の設定。MVP では 1 ユーザー 1 物件なので、単数形の resource にする（/property）
  # 部屋の削除は、入居者（契約）とつながるため今は作らない
  resource :property, only: %i[ show new create edit update ] do
    resources :rooms, only: %i[ new create edit update ]
  end

  # ⑥ 入居者一覧・⑦ 詳細・編集（1 画面）・⑧ 新規登録
  # ⑦ は詳細画面のフォームで直接更新するので edit は作らない。
  # 削除は、月次入力とつながるため今は作らない
  resources :contracts, only: %i[ index show new create update ] do
    # ⑦ の敷金の動き。返還・償却（アプリ利用前の受領も）の追加と、手で追加したものの削除
    resources :deposit_movements, only: %i[ create destroy ]
  end

  # ⑤ 月次入力。月は ?month=2026-11 で指定する（1 ユーザー 1 物件なので単数形の resource）
  resource :monthly_report, only: %i[ show update ]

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
