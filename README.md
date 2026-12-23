# devise_token_auth-identities

Built on **[devise_token_auth](https://github.com/lynndylanhurley/devise_token_auth)** (~> 1.3), the original gem by Lynn
Dylan Hurley and contributors. It stays a dependency, unchanged; this gem adds to it what is listed here.

## What is added to the original

| | devise_token_auth | with identities |
|---|---|---|
| Ways to sign in | one per user: `provider` and `uid` in `users` | many: a row of `authentications` for each (email, facebook, google…) |
| Sign in with another provider, the same person | a second user | linked to the signed-in user, or to the user with the same email when the provider confirms it |
| Sessions | in `users.tokens`, one set for all | in the identity, a set of its own for each domain (tenant): signing out of one leaves the others |
| Answer of the provider | not kept | kept in the identity (`data`), with the token for calls to its API |

How it is done: the storage behind `User#tokens` is swapped and `get_resource_from_auth_hash` of the OmniAuth controller is
overridden. The headers, the routes and the clients (ng-token-auth, j-toker…) work as with the original.

## Setup

```ruby
# Gemfile
gem 'devise_token_auth', '~> 1.3'
gem 'devise_token_auth-identities'
```

```sh
bin/rails g devise_token_auth:identities:install   # migration, model, initializer
```

```ruby
class User < ApplicationRecord
  devise :database_authenticatable, :registerable, :recoverable, :confirmable, :omniauthable
  include DeviseTokenAuth::Concerns::User
  include DeviseTokenAuth::Identities::User
end

# config/initializers/devise_token_auth_identities.rb
DeviseTokenAuth::Identities.setup do |config|
  config.domain_resolver = ->(controller) { controller.current_domain&.id }
  # which providers are believed about the email; the default is info.email_verified of the auth hash
  config.email_verified = ->(auth_hash) { auth_hash.dig('info', 'email_verified') == true }
end

# config/routes.rb
mount_devise_token_auth_for 'User', at: 'auth',
  controllers: { omniauth_callbacks: 'devise_token_auth/identities/omniauth_callbacks' }
```

The `users` table keeps devise_token_auth's `provider` and `uid` columns (the identity the
user registered with; `uid` is sent in the `uid` auth header) but needs no `tokens` column.

### Security

An account is linked by email only when `config.email_verified` says that the provider has checked the address. Do not
answer `true` for a provider that lets people type any address: whoever does so would get into somebody else's account.
Confirm the emails of your own registration too (Devise `:confirmable`).

## API

```ruby
user.authentications                   # all identities
user.authentication_for(:facebook)     # identity of a provider (current domain first)
user.session_authentication            # identity holding tokens on the current domain
authentication.credentials['token']    # provider access token from the auth hash
DeviseTokenAuth::Identities::Current.domain_id
```

To add behaviour to the OmniAuth controller, subclass it:

```ruby
class Auth::OmniauthCallbacksController < DeviseTokenAuth::OmniauthCallbacksController
  include DeviseTokenAuth::Identities::OmniauthCallbacks

  def omniauth_success
    super { |user| AfterOauthJob.perform_later(user, @identity) }
  end
end
```

## Development

```sh
bundle install
bundle exec rspec
```

CI (GitHub Actions) runs the specs on every push and pull request (Ruby 3.2, 3.3, 3.4, 4.0).

What has changed in each version: [CHANGELOG.md](CHANGELOG.md).

## Licence

[MIT](LICENSE), Aivora Labs. devise_token_auth is the work of
[its authors](https://github.com/lynndylanhurley/devise_token_auth/graphs/contributors) under its own licence (WTFPL);
none of its code is copied here.
