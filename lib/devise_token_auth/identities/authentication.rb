module DeviseTokenAuth
  module Identities
    # Concern for the authentications model: one row per user identity
    # (provider + uid) and domain. Also stores the devise_token_auth tokens
    # of the user's session on that domain.
    #
    #   class Authentication < ApplicationRecord
    #     include DeviseTokenAuth::Identities::Authentication
    #   end
    #
    # Columns: user_id, provider, uid, domain_id, data (text), tokens (json/text).
    module Authentication
      extend ActiveSupport::Concern

      included do
        belongs_to :user, inverse_of: :authentications, optional: true

        # OmniAuth auth hash (provider info and credentials)
        serialize :data, coder: JSON
        attribute :tokens, :json, default: -> { {} }

        scope :provider, ->(provider) { where(provider: provider.to_s) }
        scope :uid,      ->(uid) { where(uid: uid.to_s) }
        scope :for_domain, ->(domain_id) { where(domain_id: domain_id) }

        validates :provider, presence: true
        validates :uid, presence: true, unless: :email_provider?

        before_save :destroy_expired_tokens
      end

      def email_provider?
        provider == 'email'
      end

      def info
        (data || {}).fetch('info', {})
      end

      def credentials
        (data || {}).fetch('credentials', {})
      end

      private

      def destroy_expired_tokens
        return if tokens.blank?

        tokens.delete_if do |_client, token|
          expiry = token['expiry'] || token[:expiry]
          expiry.blank? || Time.zone.at(expiry.to_i) < Time.zone.now
        end
      end
    end
  end
end
