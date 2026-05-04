source "https://rubygems.org"

git_source(:github) { |repo| "https://github.com/#{repo}.git" }

# Rails
gem "rails", github: "rails/rails", branch: "main"
gem "ostruct"
gem "benchmark"

# Drivers
gem "pg", "~> 1.5"
gem "redis", "~> 5.4"

# Deployment
gem "puma", "~> 6.6"

# Jobs
gem "resque", "~> 2.7.0"
gem "resque-pool", "~> 0.7.1"

# Assets
# Pin to `main` — these repos renamed their default branch from `master`,
# and bundler's `github:` shorthand defaults to `master` (boot fails otherwise).
gem "propshaft", github: "rails/propshaft", branch: "main"
gem "importmap-rails", github: "rails/importmap-rails", branch: "main"

# Hotwire
gem "turbo-rails", github: "hotwired/turbo-rails", branch: "main"
gem "stimulus-rails"

# Media handling
gem "image_processing", ">= 1.2"

# Telemetry
gem "sentry-ruby"
gem "sentry-rails"

# Other
gem "bcrypt"
gem "web-push"
gem "rqrcode"
gem "rails_autolink"
gem "geared_pagination"
gem "jbuilder"
gem "net-http-persistent"
gem "kredis"
gem "platform_agent"
gem "thruster"

# base14 customizations live in a Rails engine inside this repo.
gem "base14", path: "engines/base14"

group :development, :test do
  gem "debug"
  gem "rubocop-rails-omakase", require: false
  gem "faker", require: false
  gem "brakeman", require: false
  # Auto-loads .env / .env.{environment} / .env.local before Rails boots,
  # so bin/rails, rake, etc. see the same vars docker compose reads.
  # Production uses env vars from the process manager, not this gem.
  gem "dotenv-rails"
end

group :test do
  gem "capybara"
  gem "mocha"
  gem "selenium-webdriver"
  gem "webmock", require: false
end
