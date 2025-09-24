# frozen_string_literal: true

module Daytona
  class LspServer
    module Language
      ALL = [
        JAVASCRIPT = :javascript,
        PYTHON = :python,
        TYPESCRIPT = :typescript

      ].freeze
    end

    # @return [Symbol]
    attr_reader :language_id

    # @return [String]
    attr_reader :path_to_project

    # @return [DaytonaApiClient::ToolboxApi]
    attr_reader :toolbox_api

    # @return [String]
    attr_reader :sandbox_id

    # @param language_id [Symbol]
    # @param path_to_project [String]
    # @param toolbox_api [DaytonaApiClient::ToolboxApi]
    # @param sandbox_id [String]
    def initialize(language_id:, path_to_project:, toolbox_api:, sandbox_id:)
      @language_id = language_id
      @path_to_project = path_to_project
      @toolbox_api = toolbox_api
      @sandbox_id = sandbox_id
    end

    # Starts the language server.
    # This method must be called before using any other LSP functionality.
    # It initializes the language server for the specified language and project.
    #
    # @return [void]
    def start
      toolbox_api.lsp_start(
        sandbox_id,
        DaytonaApiClient::LspServerRequest.new(language_id:, path_to_project:)
      )
    end

    # Stops the language server.
    # This method should be called when the LSP server is no longer needed to
    # free up system resources.
    #
    # @return [void]
    def stop
      toolbox_api.lsp_stop(
        sandbox_id,
        DaytonaApiClient::LspServerRequest.new(language_id:, path_to_project:)
      )
    end
  end
end
