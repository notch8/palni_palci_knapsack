# frozen_string_literal: true

RSpec.describe 'session store configuration' do
  before { skip 'REDIS_URL is not set' if ENV['REDIS_URL'].blank? }

  it "adds a 1-day anonymous expiry to Hyku's session options" do
    expect(Rails.application.config.session_store).to eq RedisSessionStore
    expect(Rails.application.config.session_options)
      .to include(expire_after: 180.days, anonymous_expire_after: 1.day, httponly: true, same_site: :lax)
  end
end
