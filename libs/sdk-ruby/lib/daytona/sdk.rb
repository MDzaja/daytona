# frozen_string_literal: true

require 'dotenv'
Dotenv.load('.env.local', '.env')
require 'daytona_api_client'

require_relative 'sdk/version'
require_relative 'config'
require_relative 'daytona'

module Daytona
  module Sdk
    class Error < StandardError; end
    # Your code goes here...
  end
end
