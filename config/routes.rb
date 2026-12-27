# frozen_string_literal: true

Rails.application.routes.draw do
  mount LetterOpenerWeb::Engine, at: '/letter_opener' if Rails.env.development?

  devise_for :users, controllers: {
    confirmations: 'users/confirmations',
    registrations: 'users/registrations',
    sessions: 'users/sessions'
  }

  resource :about, only: :show
  resources :blocks, param: :user_id, only: %i[index create destroy]
  resource :donation, path: 'donations', only: :show
  resource :export, path: 'exports', only: :show
  resources :favorites, param: :post_id, only: %i[index create destroy]
  resources :notifications, only: :index

  namespace :posts, path: 'tanka' do
    resource :my_search, path: 'my-search', only: :show
    resource :popular, only: :show
    resource :search, only: :show
  end
  resources :posts, path: 'tanka' do
    scope module: :posts do
      resources :followers, only: :index
    end
  end

  resource :privacy, only: :show
  resource :profile, only: %i[edit update]
  resources :relationships, param: :user_id, only: %i[create destroy]
  resource :terms, only: :show
  resource :timeline, only: :show

  namespace :users, path: 'kajin' do
    resource :search, only: :show
  end
  resources :users, path: 'kajin', only: %i[index show] do
    scope module: :users do
      resources :followees, only: :index
      resources :followers, only: :index
    end
  end

  get '/users', to: redirect('/users/edit')
  root to: 'posts/populars#show'
end
