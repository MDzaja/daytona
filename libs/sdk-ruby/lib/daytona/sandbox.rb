# frozen_string_literal: true

module Daytona
  class Sandbox
    # @return [DaytonaApiClient::Sandbox]
    attr_reader :response_dto

    # @return [Daytona::Config]
    attr_reader :config

    # @return [DaytonaApiClient::SandboxApi]
    attr_reader :sandbox_api

    # @params response_dto [DaytonaApiClient::Sandbox]
    # @params config [Daytona::Config]
    # @params sandbox_api [DaytonaApiClient::SandboxApi]
    def initialize(response_dto:, config:, sandbox_api:)
      @response_dto = response_dto
      @config = config
      @sandbox_api = sandbox_api
    end
  end
end
