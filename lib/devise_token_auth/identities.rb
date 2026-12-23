require 'devise_token_auth'
require 'devise_token_auth/identities/version'

module DeviseTokenAuth
  # Extension of devise_token_auth:
  #
  # * identities — a user has many authentications (email, facebook, ...);
  #   signing in with a provider links it to the existing user;
  # * per-domain sessions — auth tokens are kept in the authentication of the
  #   current domain, so a user has independent sessions on every domain.
  #
  #   DeviseTokenAuth::Identities.setup do |config|
  #     config.domain_resolver = ->(controller) { controller.current_domain&.id }
  #   end
  module Identities
    autoload :Current,          'devise_token_auth/identities/current'
    autoload :Authentication,   'devise_token_auth/identities/authentication'
    autoload :User,             'devise_token_auth/identities/user'
    autoload :Controller,       'devise_token_auth/identities/controller'
    autoload :OmniauthCallbacks, 'devise_token_auth/identities/omniauth_callbacks'

    # Model storing identities and tokens.
    mattr_accessor :authentication_class_name, default: 'Authentication'

    # ->(controller) { domain id } — the domain (tenant) whose session is used for the request.
    mattr_accessor :domain_resolver, default: ->(_controller) {}

    # ->(auth_hash) { true/false } — whether the provider confirms that the email belongs to the person. Only then the
    # provider is linked to the user with the same email: otherwise anybody could take an account over by an account of
    # a provider with somebody else's address.
    mattr_accessor :email_verified, default: ->(auth_hash) { [true, 'true'].include?(auth_hash.dig('info', 'email_verified')) }

    def self.setup
      yield self
    end

    def self.authentication_class
      authentication_class_name.constantize
    end
  end
end

require 'devise_token_auth/identities/engine'
