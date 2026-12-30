# frozen_string_literal: true

# OVERRIDE Hyku v7.1.3 config/initializers/session_store.rb: Expires sessions with nobody logged in after 1 day.
#   Remove once samvera/hyku#3695 is released.
if ENV['REDIS_URL'].present?
  require_relative '../../lib/middleware/redis_session_store'

  Rails.application.config.session_store RedisSessionStore,
    **Rails.application.config.session_options, anonymous_expire_after: 1.day
end
