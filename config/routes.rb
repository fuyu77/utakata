# frozen_string_literal: true

Rails.application.routes.draw do
  mount LetterOpenerWeb::Engine, at: '/letter_opener' if Rails.env.development?

  devise_for :users, controllers: {
    confirmations: 'users/confirmations',
    registrations: 'users/registrations',
    sessions: 'users/sessions'
  }

  resource :about, only: :show
  resources :blocks, only: :index
  resource :donation, path: 'donations', only: :show
  resource :export, only: :show
  resources :favorites, only: :index
  resources :notifications, only: :index

  namespace :posts, path: 'tanka' do
    resource :my_search, path: 'my-search', only: :show
    resource :popular, only: :show
    resource :search, only: :show
  end
  resources :posts, path: 'tanka' do
    scope module: :posts do
      resource :favorite, only: %i[create destroy]
      resources :followers, only: :index
    end
  end

  resource :privacy, only: :show
  resource :profile, only: %i[edit update]
  resource :terms, only: :show
  resource :timeline, only: :show

  namespace :users, path: 'kajin' do
    resource :search, only: :show
  end
  resources :users, path: 'kajin', only: %i[index show] do
    scope module: :users do
      resource :block, only: %i[create destroy]
      resources :followees, only: :index
      resources :followers, only: :index
      resource :relationship, only: %i[create destroy]
    end
  end

  root to: 'posts/populars#show'
end
