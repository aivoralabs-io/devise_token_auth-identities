require_relative 'lib/devise_token_auth/identities/version'

Gem::Specification.new do |s|
  s.name        = 'devise_token_auth-identities'
  s.version     = DeviseTokenAuth::Identities::VERSION
  s.authors     = ['Aivora Labs']
  s.summary     = 'Multiple identities and per-domain sessions for devise_token_auth'
  s.description = 'Extends devise_token_auth: one user can sign in with several providers ' \
                  '(email, facebook, ...), and auth tokens are stored per domain (tenant) ' \
                  'in a separate authentications table.'
  s.homepage    = 'https://github.com/aivoralabs-io/devise_token_auth-identities'
  s.license     = 'MIT'
  s.metadata    = {
    'source_code_uri' => s.homepage,
    'changelog_uri' => "#{s.homepage}/blob/main/CHANGELOG.md",
    'bug_tracker_uri' => "#{s.homepage}/issues",
    'rubygems_mfa_required' => 'true'
  }

  s.required_ruby_version = '>= 3.2'
  s.files = Dir['{app,lib}/**/*', 'CHANGELOG.md', 'LICENSE', 'README.md']

  s.add_dependency 'devise_token_auth', '~> 1.3'
  s.add_dependency 'rails', '>= 7.2'
end
