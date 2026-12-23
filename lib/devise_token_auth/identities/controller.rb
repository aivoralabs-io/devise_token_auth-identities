module DeviseTokenAuth
  module Identities
    # Included into all controllers: resolves the current domain before
    # devise_token_auth authenticates the request.
    module Controller
      extend ActiveSupport::Concern

      included do
        prepend_before_action :set_identities_domain
      end

      private

      def set_identities_domain
        Current.domain_id = DeviseTokenAuth::Identities.domain_resolver&.call(self)
      end
    end
  end
end
