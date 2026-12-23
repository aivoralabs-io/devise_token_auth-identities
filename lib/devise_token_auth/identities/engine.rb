module DeviseTokenAuth
  module Identities
    class Engine < ::Rails::Engine
      initializer 'devise_token_auth_identities.controller' do
        ActiveSupport.on_load(:action_controller_base) { include DeviseTokenAuth::Identities::Controller }
        ActiveSupport.on_load(:action_controller_api) { include DeviseTokenAuth::Identities::Controller }
      end
    end
  end
end
