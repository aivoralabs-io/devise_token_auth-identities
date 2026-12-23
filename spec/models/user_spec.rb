require 'spec_helper'

RSpec.describe DeviseTokenAuth::Identities::User do
  let(:user) { create_user }

  it 'keeps tokens per domain in authentications' do
    headers1 = with_domain(1) { user.create_new_auth_token }
    headers2 = with_domain(2) { user.create_new_auth_token }

    expect(with_domain(1) { User.find(user.id).valid_token?(headers1['access-token'], headers1['client']) }).to be(true)
    expect(with_domain(2) { User.find(user.id).valid_token?(headers2['access-token'], headers2['client']) }).to be(true)
    expect(with_domain(2) { User.find(user.id).valid_token?(headers1['access-token'], headers1['client']) }).to be(false)
    expect(user.authentications.order(:domain_id).pluck(:domain_id, :provider)).to eq([[1, 'email'], [2, 'email']])
  end

  it 'does not create authentications when the user is saved without a session' do
    user.update!(name: 'New name')
    expect(user.authentications.count).to eq(0)
  end

  it 'keeps the session uid in sync with the email' do
    with_domain(1) { user.create_new_auth_token }
    user.update!(email: 'changed@example.com')
    expect(user.reload.authentications.first.uid).to eq('changed@example.com')
  end

  it 'removes expired tokens' do
    headers = with_domain(1) do
      user.tokens['old'] = { 'token' => 'x', 'expiry' => 1.day.ago.to_i }
      user.create_new_auth_token
    end
    expect(user.authentications.first.tokens.keys).to eq([headers['client']])
  end

  describe '#authentication_for' do
    before do
      user.authentications.create!(provider: 'github', uid: '1', domain_id: 1)
      user.authentications.create!(provider: 'github', uid: '1', domain_id: 2)
    end

    it 'prefers the identity of the current domain' do
      expect(with_domain(2) { user.authentication_for(:github) }.domain_id).to eq(2)
    end

    it 'returns nil for an unknown provider' do
      expect(user.authentication_for(:google)).to be_nil
    end
  end
end
