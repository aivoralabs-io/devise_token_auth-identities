require 'rails/generators/active_record'

module DeviseTokenAuth
  module Identities
    # rails g devise_token_auth:identities:install
    class InstallGenerator < Rails::Generators::Base
      include ActiveRecord::Generators::Migration

      source_root File.expand_path('templates', __dir__)

      def create_migration_file
        migration_template 'create_authentications.rb.erb', 'db/migrate/devise_token_auth_create_authentications.rb'
      end

      def create_model
        template 'authentication.rb.erb', 'app/models/authentication.rb'
      end

      def create_initializer
        template 'initializer.rb.erb', 'config/initializers/devise_token_auth_identities.rb'
      end
    end
  end
end
