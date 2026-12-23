require_relative 'support/test_app'
require 'rspec/rails'

module IdentitiesHelpers
  def with_domain(domain_id, &block)
    DeviseTokenAuth::Identities::Current.set(domain_id: domain_id, &block)
  end

  def create_user(email: 'user@example.com')
    User.create!(email: email, password: 'secret123', password_confirmation: 'secret123')
  end
end

RSpec.configure do |config|
  config.use_transactional_fixtures = true
  config.include IdentitiesHelpers
  config.expect_with(:rspec) { |c| c.syntax = :expect }
  config.disable_monkey_patching!
  config.order = :random
end
