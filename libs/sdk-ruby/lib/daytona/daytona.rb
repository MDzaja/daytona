# frozen_string_literal: true

require 'uri'
require 'json'

module Daytona
  class Daytona # rubocop:disable Metrics/ClassLength
    # @return [Daytona::Config]
    attr_reader :config

    # @return [DaytonaApiClient]
    attr_reader :api_client

    # @return [DaytonaApiClient::SandboxApi]
    attr_reader :sandbox_api

    # @return [DaytonaApiClient::ToolboxApi]
    attr_reader :toolbox_api

    # @return [Daytona::VolumeService]
    attr_reader :volume

    # @param config [Daytona::Config] Configuration options. Defaults to Daytona::Config.new
    def initialize(config = Config.new)
      @config = config
      ensure_access_token_defined
      @api_client = build_api_client
      @sandbox_api = DaytonaApiClient::SandboxApi.new(api_client)
      @toolbox_api = DaytonaApiClient::ToolboxApi.new(api_client)
      @volume = VolumeService.new(DaytonaApiClient::VolumesApi.new(api_client))
    end

    # Creates a sandbox with the specified parameters
    #
    # @param params [Hash<Symbol, Object>] Sandbox creation parameters
    # @option params [String] :snapshot The ID or name of the snapshot used for the sandbox
    # @option params [String] :user The user associated with the project
    # @option params [Hash<String, String>] :env Environment variables for the sandbox
    # @option params [Hash<String, String>] :labels Labels for the sandbox
    # @option params [Boolean] :public Whether the sandbox http preview is publicly accessible
    # @option params [String] :target The target (region) where the sandbox will be created
    # @option params [Integer] :cpu CPU cores allocated to the sandbox
    # @option params [Integer] :gpu GPU units allocated to the sandbox
    # @option params [Integer] :memory Memory allocated to the sandbox in GB
    # @option params [Integer] :disk Disk space allocated to the sandbox in GB
    # @option params [Integer] :auto_stop_interval Auto-stop interval in minutes (0 means disabled)
    # @option params [Integer] :auto_archive_interval Auto-archive interval in minutes (0 means the maximum interval will be used)
    # @option params [Integer] :auto_delete_interval Auto-delete interval in minutes (negative value means disabled, 0 means delete immediately upon stopping)
    # @option params [Array<DaytonaApiClient::SandboxVolume>] :volumes Array of volumes to attach to the sandbox
    # @option params [Boolean] :network_block_all Whether to block all network access for the sandbox
    # @option params [String] :network_allow_list Comma-separated list of allowed CIDR network addresses for the sandbox
    # @option params [DaytonaApiClient::CreateBuildInfo] :build_info Build information for the sandbox
    # @return [Daytona::Sandbox] The created sandbox
    # @raise [Daytona::Sdk::Error] If auto_stop_interval or auto_archive_interval is negative
    def create(params = {}) # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity, Metrics/MethodLength, Metrics/PerceivedComplexity
      labels = params.fetch(:labels, {})
      labels[LABEL_CODE_TOOLBOX_LANGUAGE] = params[:language] if params[:language]

      raise Sdk::Error, 'auto_stop_interval must be a non-negative integer' if params[:auto_stop_interval]&.negative?

      if params[:auto_archive_interval]&.negative?
        raise Sdk::Error, 'auto_archive_interval must be a non-negative integer'
      end

      if params[:ephemeral] && params[:auto_delete_interval] && !params[:auto_delete_interval].zero?
        api_client.config.logger.warn(
          'ephemeral and autoDeleteInterval cannot be used together. If ephemeral is true, autoDeleteInterval will be \
          ignored and set to 0.'
        )
        params[:auto_delete_interval] = 0
      end

      to_sandbox(
        sandbox_dto: sandbox_api.create_sandbox(
          DaytonaApiClient::CreateSandbox.new(
            snapshot: params[:snapshot],
            user: params[:user],
            env: params.fetch(:env, {}),
            labels: labels,
            public: params[:public],
            network_block_all: params[:network_block_all],
            network_allow_list: params[:network_allow_list],
            target: params.fetch(:target, config.target),
            cpu: params[:cpu],
            gpu: params[:gpu],
            memory: params[:memory],
            disk: params[:disk],
            auto_stop_interval: params[:auto_stop_interval],
            auto_archive_interval: params[:auto_archive_interval],
            auto_delete_interval: params[:auto_delete_interval],
            volumes: params[:volumes],
            build_info: params[:build_info]
          )
        ),
        code_toolbox: code_toolbox_from_language(params[:language]&.to_sym)
      )
    end

    # Deletes a Sandbox.
    #
    # @param sandbox [Daytona::Sandbox]
    # @return [void]
    def delete(sandbox) = sandbox.delete

    # Gets a Sandbox by its ID.
    #
    # @param id [String]
    # @return [Daytona::Sandbox]
    def get(id)
      sandbox_dto = sandbox_api.get_sandbox(id)
      to_sandbox(sandbox_dto:, code_toolbox: code_toolbox_from_labels(sandbox_dto.labels))
    end

    # Finds a Sandbox by its ID or labels.
    #
    # @param id [String, Nil]
    # @param labels [Hash<String, String>]
    # @return [Daytona::Sandbox]
    # @raise [Daytona::Sdk::Error]
    def find_one(id: nil, labels: nil)
      return get(id) if id

      sandboxes = list(labels)
      raise Sdk::Error, "No sandbox found with labels #{labels}" if sandboxes.empty?

      sandboxes.first
    end

    # Lists Sandboxes filtered by labels.
    #
    # @param labels [Hash<String, String>]
    # @return [Array<Daytona::Sandbox>]
    def list(labels = {})
      sandbox_api
        .list_sandboxes(labels: JSON.dump(labels))
        .map { |sandbox_dto| to_sandbox(sandbox_dto:, code_toolbox: code_toolbox_from_labels(sandbox_dto.labels)) }
    end

    # Starts a Sandbox and waits for it to be ready.
    #
    # @param sandbox [Daytona::Sandbox]
    # @param timeout [Numeric] Maximum wait time in seconds (defaults to 60 s).
    # @return [void]
    def start(sandbox, timeout = Sandbox::DEFAULT_TIMEOUT) = sandbox.start(timeout)

    # Stops a Sandbox and waits for it to be stopped.
    #
    # @param sandbox [Daytona::Sandbox]
    # @param timeout [Numeric] Maximum wait time in seconds (defaults to 60 s).
    # @return [void]
    def stop(sandbox, timeout = Sandbox::DEFAULT_TIMEOUT) = sandbox.stop(timeout)

    private

    # @return [void]
    # @raise [Daytona::Sdk::Error]
    def ensure_access_token_defined
      return if config.api_key

      raise Sdk::Error, 'API key or JWT token is required' unless config.jwt_token
      raise Sdk::Error, 'Organization ID is required when using JWT token' unless config.organization_id
    end

    # @return [DaytonaApiClient::ApiClient]
    def build_api_client
      DaytonaApiClient::ApiClient.new(api_client_config).tap do |client|
        client.default_headers[HEADER_SOURCE] = SOURCE_RUBY
        client.default_headers[HEADER_SDK_VERSION] = Sdk::VERSION
        client.default_headers[HEADER_ORGANIZATION_ID] = config.organization_id if config.jwt_token
      end
    end

    # @return [DaytonaApiClient::Configuration]
    def api_client_config
      DaytonaApiClient::Configuration.new.configure do |api_config|
        uri = URI(config.api_url)
        api_config.scheme = uri.scheme
        api_config.host = uri.host
        api_config.base_path = uri.path

        api_config.access_token_getter = proc { config.api_key }
        api_config
      end
    end

    # @param sandbox_dto [DaytonaApiClient::Sandbox]
    # @param code_toolbox [Daytona::SandboxPythonCodeToolbox, Daytona::SandboxTsCodeToolbox]
    # @return [Daytona::Sandbox]
    def to_sandbox(sandbox_dto:, code_toolbox:)
      Sandbox.new(sandbox_dto:, config:, sandbox_api:, toolbox_api:, code_toolbox:)
    end

    # Converts a language to a code toolbox
    #
    # @param language [Symbol]
    # @return [Daytona::CodeToolbox]
    # @raise [Daytona::Sdk::Error] If the language is not supported
    def code_toolbox_from_language(language)
      case language
      when CodeLanguage::PYTHON, nil
        SandboxPythonCodeToolbox.new
      when SandboxTsCodeToolbox, CodeLanguage::TYPESCRIPT
        SandboxTsCodeToolbox.new
      else
        raise Sdk::Error, "Unsupported language: #{language}"
      end
    end

    # Get code toolbox from Sandbox labels
    #
    # @param labels [Hash<String, String>]
    # @return [Daytona::CodeToolbox]
    def code_toolbox_from_labels(labels) = code_toolbox_from_language(labels[LABEL_CODE_TOOLBOX_LANGUAGE]&.to_sym)

    SOURCE_RUBY = 'ruby-sdk'
    private_constant :SOURCE_RUBY

    HEADER_SOURCE = 'X-Daytona-Source'
    private_constant :HEADER_SOURCE

    HEADER_SDK_VERSION = 'X-Daytona-SDK-Version'
    private_constant :HEADER_SDK_VERSION

    HEADER_ORGANIZATION_ID = 'X-Daytona-Organization-ID'
    private_constant :HEADER_ORGANIZATION_ID

    LABEL_CODE_TOOLBOX_LANGUAGE = 'code-toolbox-language'
    private_constant :LABEL_CODE_TOOLBOX_LANGUAGE
  end
end
