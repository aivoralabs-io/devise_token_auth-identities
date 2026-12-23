module DeviseTokenAuth
  module Identities
    # Ready-made controller:
    #   mount_devise_token_auth_for 'User', at: 'auth',
    #     controllers: { omniauth_callbacks: 'devise_token_auth/identities/omniauth_callbacks' }
    class OmniauthCallbacksController < DeviseTokenAuth::OmniauthCallbacksController
      include DeviseTokenAuth::Identities::OmniauthCallbacks
    end
  end
end
