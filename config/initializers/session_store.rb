# frozen_string_literal: true

# OVERRIDE Hyku v7.1.0 config/initializers/session_store.rb: Expires sessions with nobody logged in after 1 day.
#   Remove once samvera/hyku#3695 is released.
session_options = Rails.application.config.session_options

# This file loads both before and after Hyku's initializers; only Hyku's Redis store sets a url.
if session_options&.key?(:url)
  require HykuKnapsack::Engine.root.join('lib', 'middleware', 'redis_session_store').to_s

  Rails.application.config.session_store RedisSessionStore, **session_options, anonymous_expire_after: 1.day
end
