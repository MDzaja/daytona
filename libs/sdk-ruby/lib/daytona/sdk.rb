# frozen_string_literal: true

require 'dotenv'
Dotenv.load('.env.local', '.env')
require 'daytona_api_client'

require_relative 'sdk/version'
require_relative 'config'
require_relative 'daytona'
require_relative 'lsp_server'
require_relative 'sandbox'
require_relative 'volume'
require_relative 'volume_service'

module Daytona
  module Sdk
    class Error < StandardError; end
    # Your code goes here...
  end
end
