module DeviseTokenAuth
  module Identities
    # Concern for the devise_token_auth resource (include after
    # DeviseTokenAuth::Concerns::User). devise_token_auth keeps working with
    # `tokens`; here they are read from and written to the authentication of
    # the current domain instead of a users column.
    #
    # The users table keeps devise_token_auth's `provider` and `uid` columns:
    # they describe the identity the user registered with and are what the
    # `uid` auth header contains.
    module User
      extend ActiveSupport::Concern

      included do
        has_many :authentications, class_name: DeviseTokenAuth::Identities.authentication_class_name,
                                   inverse_of: :user, dependent: :destroy

        after_save :save_session_authentications
      end

      # Tokens of the session on the current domain.
      def tokens
        session_authentication.tokens ||= {}
      end

      def tokens=(value)
        session_authentication.tokens = value || {}
      end

      # Authentication holding the session (tokens) of the user on a domain.
      def session_authentication(domain_id = Current.domain_id)
        @session_authentications ||= {}
        @session_authentications[domain_id] ||= begin
          auth_provider = provider.presence || 'email'
          # not built through the association: an unused session must not be autosaved
          authentication = (persisted? && authentications.for_domain(domain_id).provider(auth_provider).first) ||
                           DeviseTokenAuth::Identities.authentication_class.new(domain_id: domain_id, provider: auth_provider)
          authentication.uid = uid.presence || email
          authentication
        end
      end

      # Use an identity as the session holder when it is the identity the user registered
      # with (users signed up through a provider keep tokens in that provider's identity).
      def assign_session_authentication(authentication, domain_id = Current.domain_id)
        return unless authentication.provider == (provider.presence || 'email')

        (@session_authentications ||= {})[domain_id] = authentication
      end

      # Identity of a provider on the current domain (or any domain if none matches).
      def authentication_for(provider, domain_id = Current.domain_id)
        scope = authentications.provider(provider).order(updated_at: :desc)
        scope.for_domain(domain_id).first || scope.first
      end

      def reload(*)
        @session_authentications = nil
        super
      end

      private

      def save_session_authentications
        (@session_authentications || {}).each_value do |authentication|
          authentication.uid = uid.presence || email
          next if authentication.new_record? ? authentication.tokens.blank? : !authentication.changed?

          authentication.user = self
          authentication.save!
        end
      end
    end
  end
end
