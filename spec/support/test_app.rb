# Minimal Rails application for the specs (in-memory SQLite).
ENV['RAILS_ENV'] = 'test'
ENV['DATABASE_URL'] = 'sqlite3::memory:' # tests use in-memory SQLite

require 'rails'
require 'active_record/railtie'
require 'action_controller/railtie'
require 'action_mailer/railtie'
require 'devise'
require 'omniauth'
require 'devise_token_auth/identities'

class TestApp < Rails::Application
  config.root = File.expand_path('tmp', __dir__)
  config.eager_load = false
  config.secret_key_base = 'test' * 16
  config.logger = Logger.new(nil)
  config.hosts.clear
  config.action_dispatch.show_exceptions = :none
  config.active_support.deprecation = :silence
  config.action_mailer.default_url_options = { host: 'example.com' }
  config.session_store :cookie_store, key: '_test'
end

Devise.setup do |config|
  require 'devise/orm/active_record'
  config.mailer_sender = 'test@example.com'
  config.omniauth :developer
end

DeviseTokenAuth.setup do |config|
  config.change_headers_on_each_request = false
end

DeviseTokenAuth::Identities.setup do |config|
  config.domain_resolver = ->(controller) { controller.request.headers['X-Domain']&.to_i }
end

OmniAuth.config.test_mode = true
OmniAuth.config.logger = Logger.new(nil)
OmniAuth.config.allowed_request_methods = %i[get post]

TestApp.initialize!

ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table :users do |t|
    t.string :provider, null: false, default: 'email'
    t.string :uid, null: false, default: ''
    t.string :email
    t.string :name
    t.string :encrypted_password, null: false, default: ''
    t.string :reset_password_token
    t.datetime :reset_password_sent_at
    t.boolean :allow_password_change, default: false
    t.timestamps
  end

  create_table :authentications do |t|
    t.references :user
    t.integer :domain_id
    t.string :provider, null: false, default: 'email'
    t.string :uid, null: false, default: ''
    t.text :data
    t.json :tokens
    t.timestamps
  end
  add_index :authentications, %i[uid provider domain_id], unique: true
end

class Authentication < ActiveRecord::Base
  include DeviseTokenAuth::Identities::Authentication
end

class User < ActiveRecord::Base
  devise :database_authenticatable, :registerable, :recoverable, :omniauthable
  include DeviseTokenAuth::Concerns::User
  include DeviseTokenAuth::Identities::User
end

class ApplicationController < ActionController::Base
  include DeviseTokenAuth::Concerns::SetUserByToken
  protect_from_forgery with: :null_session
end

class ProfilesController < ApplicationController
  before_action :authenticate_user!

  def show
    render json: { id: current_user.id }
  end
end

Rails.application.routes.draw do
  mount_devise_token_auth_for 'User', at: 'auth',
    controllers: { omniauth_callbacks: 'devise_token_auth/identities/omniauth_callbacks' }
  get 'profile' => 'profiles#show'
end
# Devise configures warden on the first routes finalize (during initialize!, before
# the routes above existed): configure it again for the User mapping.
Devise.class_variable_set(:@@warden_configured, nil)
Devise.configure_warden!


