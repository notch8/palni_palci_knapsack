# frozen_string_literal: true
# see https://github.com/kbrock/bundler-inject/tree/gem_path

# specify one or more ruby files in this directory to be injected into bundler
# you can use `gem` to add new gems, `override_gem` to change an existing gem
# or `ensure_gem` to make sure a gem is there w/o worrying about if it is an
# override or not

ensure_gem "sentry-ruby"
ensure_gem "sentry-rails"
ensure_gem "cancancan", "~> 3.0" # cancancan is bundling to v1.17.0 but we need at least 3.0
ensure_gem 's3_migration', '~> 0.1.1' # utility gem for moving from EFS to S3 for storage
override_gem "willow_sword", github: "notch8/willow_sword", tag: "v0.9.2"
override_gem "riiif", "~> 2.9"

# OVERRIDE Bulkrax v9.5.1, backporting v9.5.2 (the version Hyku v7.2.2 ships):
# picks up a dependency fix ahead of hyrax-webapp's own constraint. Remove
# once the submodule vendors a Hyku release at or past v7.2.2.
override_gem "bulkrax", "~> 9.5.2"

# OVERRIDE iiif_print 3.1.1 (hyrax-webapp's pin): 3.3.1 deletes its OCR and JP2 scratch files. Remove once the submodule locks >= 3.3.1.
override_gem "iiif_print", "~> 3.3.1"
