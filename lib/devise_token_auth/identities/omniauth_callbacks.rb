module DeviseTokenAuth
  module Identities
    # Concern for an OmniAuth callbacks controller:
    #
    #   class Auth::OmniauthCallbacksController < DeviseTokenAuth::OmniauthCallbacksController
    #     include DeviseTokenAuth::Identities::OmniauthCallbacks
    #   end
    #
    # The provider identity is looked up on the current domain; when it is new it
    # is linked to the signed-in user, or to the user with the same email when the
    # provider confirms it (Identities.email_verified), and only then a new user is
    # registered. The OmniAuth auth hash is stored in
    # the identity (`data`).
    module OmniauthCallbacks
      extend ActiveSupport::Concern

      def omniauth_success
        super do |resource|
          @identity.user = resource
          @identity.data = auth_hash.to_hash.except('extra')
          @identity.save!
          yield resource if block_given?
        end
      end

      protected

      def get_resource_from_auth_hash
        provider = auth_hash['provider'].to_s
        uid = auth_hash['uid'].to_s
        @identity = DeviseTokenAuth::Identities.authentication_class
                      .for_domain(Current.domain_id).provider(provider).uid(uid).first

        @resource = @identity&.user || identities_resource_to_link || identities_resource_by_email
        if @resource.nil?
          @resource = resource_class.where(uid: uid, provider: provider).first_or_initialize
          @resource.email ||= auth_hash.dig('info', 'email').presence&.downcase if @resource.respond_to?(:email=)
          handle_new_resource if @resource.new_record?
          assign_provider_attrs(@resource, auth_hash)
        end

        if assign_whitelisted_params?
          extra_params = whitelisted_params
          @resource.assign_attributes(extra_params) if extra_params
        end

        @identity ||= DeviseTokenAuth::Identities.authentication_class.new(domain_id: Current.domain_id,
                                                                           provider: provider, uid: uid)
        @resource.assign_session_authentication(@identity)
        @resource
      end

      # Resource class from the OmniAuth params, limited to Devise mapped classes
      # (devise_token_auth scans ObjectSpace and relies on Kernel#pretty_print_inspect,
      # which exists only when 'pp' is loaded).
      def resource_class(_mapping = nil)
        return @resource_class if defined?(@resource_class)

        name = omniauth_params['resource_class'].presence || params['resource_class'].presence
        @resource_class = Devise.mappings.values.map(&:to).find { |klass| klass.name == name }
        raise 'No resource_class found' if @resource_class.nil?

        @resource_class
      end

      # The user signed in when the provider is being connected (Devise session).
      def identities_resource_to_link
        warden.user(Devise::Mapping.find_scope!(resource_class)) if respond_to?(:warden, true)
      end

      def identities_resource_by_email
        email = auth_hash.dig('info', 'email').presence&.downcase
        resource_class.find_by(email: email) if email && DeviseTokenAuth::Identities.email_verified.call(auth_hash)
      end
    end
  end
end
