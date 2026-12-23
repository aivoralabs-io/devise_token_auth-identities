require 'spec_helper'

RSpec.describe 'Identities', type: :request do
  def sign_in_headers(domain_id)
    post '/auth/sign_in', params: { email: 'user@example.com', password: 'secret123' },
                          headers: { 'X-Domain' => domain_id.to_s }
    expect(response).to have_http_status(:success)
    response.headers.slice('access-token', 'client', 'uid').merge('X-Domain' => domain_id.to_s)
  end

  # Full OmniAuth flow in test mode:
  # /auth/developer -> /omniauth/developer (request phase) -> /omniauth/developer/callback
  # -> devise_token_auth redirect_callbacks -> /auth/developer/callback (omniauth_success)
  def omniauth_sign_in(domain_id)
    headers = { 'X-Domain' => domain_id.to_s }
    get '/auth/developer', params: { auth_origin_url: 'http://origin.test/' }, headers: headers
    follow_redirect!(headers: headers) while response.redirect? && !response.location.start_with?('http://origin.test/')
    # devise_token_auth redirects back to the client with the credentials
    expect(response.location).to match(/auth_token=/)
  end

  def mock_auth(uid:, email:, email_verified: true)
    OmniAuth.config.mock_auth[:developer] = OmniAuth::AuthHash.new(
      provider: 'developer', uid: uid, info: { email: email, email_verified: email_verified, name: 'Test' },
      credentials: { token: 'oauth-token', expires_at: 1.hour.from_now.to_i }
    )
  end

  describe 'sessions' do
    before { create_user }

    it 'are valid only on their domain' do
      headers = sign_in_headers(1)

      get '/profile', headers: headers
      expect(response).to have_http_status(:success)

      get '/profile', headers: headers.merge('X-Domain' => '2')
      expect(response).to have_http_status(:unauthorized)
    end

    it 'sign out removes the token of the domain only' do
      headers1 = sign_in_headers(1)
      headers2 = sign_in_headers(2)

      delete '/auth/sign_out', headers: headers1
      expect(response).to have_http_status(:success)

      get '/profile', headers: headers1
      expect(response).to have_http_status(:unauthorized)
      get '/profile', headers: headers2
      expect(response).to have_http_status(:success)
    end
  end

  describe 'omniauth' do
    it 'links the provider to the user with the same email' do
      user = create_user
      mock_auth(uid: '42', email: 'user@example.com')

      omniauth_sign_in(1)

      expect(User.count).to eq(1)
      identity = user.authentications.find_by!(provider: 'developer')
      expect(identity.uid).to eq('42')
      expect(identity.credentials['token']).to eq('oauth-token')
    end

    it 'does not link the provider by an email it has not confirmed' do
      user = create_user

      [false, nil].each do |verified|
        mock_auth(uid: '42', email: 'user@example.com', email_verified: verified)
        omniauth_sign_in(1)
      end

      expect(user.authentications.where(provider: 'developer')).to be_empty
      expect(user.reload.authentications.flat_map { |one| one.tokens.keys }).to be_empty
      expect(User.where(provider: 'developer', uid: '42').count).to eq(1)
    end

    it 'asks the application whether the email is confirmed' do
      user = create_user
      was = DeviseTokenAuth::Identities.email_verified
      DeviseTokenAuth::Identities.email_verified = ->(auth_hash) { auth_hash['provider'] == 'developer' }
      mock_auth(uid: '42', email: 'user@example.com', email_verified: nil)

      omniauth_sign_in(1)

      expect(user.authentications.pluck(:provider)).to include('developer')
    ensure
      DeviseTokenAuth::Identities.email_verified = was
    end

    it 'registers a new user and keeps the session in the provider identity' do
      mock_auth(uid: '7', email: 'new@example.com')

      omniauth_sign_in(1)

      user = User.find_by!(email: 'new@example.com')
      expect([user.provider, user.uid]).to eq(%w[developer 7])
      expect(user.authentications.count).to eq(1)
      expect(user.authentications.first.tokens).to be_present
    end

    it 'adds an identity for every domain' do
      mock_auth(uid: '7', email: 'new@example.com')

      omniauth_sign_in(1)
      omniauth_sign_in(2)

      expect(User.count).to eq(1)
      expect(User.first.authentications.order(:domain_id).pluck(:domain_id)).to eq([1, 2])
    end
  end
end
