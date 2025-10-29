# frozen_string_literal: true

module Daytona
  class SnapshotService # rubocop:disable Metrics/ClassLength
    SNAPSHOTS_FETCH_LIMIT = 200

    # @param snapshots_api [DaytonaApiClient::SnapshotsApi] The snapshots API client
    # @param object_storage_api [DaytonaApiClient::ObjectStorageApi] The object storage API client
    def initialize(snapshots_api:, object_storage_api:)
      @snapshots_api = snapshots_api
      @object_storage_api = object_storage_api
    end

    # List all Snapshots.
    #
    # @param page [Integer, Nil]
    # @param limit [Integer, Nil]
    # @return [Daytona::PaginatedResource] Paginated list of all Snapshots
    # @raise [Daytona::Sdk::Error]
    #
    # @example
    #   daytona = Daytona::Daytona.new
    #   response = daytona.snapshot.list(page: 1, limit: 10)
    #   snapshots.items.each { |snapshot| puts "#{snapshot.name} (#{snapshot.image_name})" }
    def list(page: nil, limit: nil)
      raise Sdk::Error, 'page must be positive integer' if page && page < 1

      raise Sdk::Error, 'limit must be positive integer' if limit && limit < 1

      response = snapshots_api.get_all_snapshots(page:, limit:)
      PaginatedResource.new(
        total: response.total,
        page: response.page,
        total_pages: response.total_pages,
        items: response.items.map { |snapshot_dto| Snapshot.from_dto(snapshot_dto) }
      )
    end

    # Delete a Snapshot.
    #
    # @param snapshot [Daytona::Snapshot] Snapshot to delete
    # @return [void]
    #
    # @example
    #   daytona = Daytona::Daytona.new
    #   snapshot = daytona.snapshot.get("demo")
    #   daytona.snapshot.delete(snapshot)
    #   puts "Snapshot deleted"
    def delete(snapshot) = snapshots_api.remove_snapshot(snapshot.id)

    # Get a Snapshot by name.
    #
    # @param name [String] Name of the Snapshot to get
    # @return [Daytona::Snapshot] The Snapshot object
    #
    # @example
    #   daytona = Daytona::Daytona.new
    #   snapshot = daytona.snapshot.get("demo")
    #   puts "#{snapshot.name} (#{snapshot.image_name})"
    def get(name) = Snapshot.from_dto(snapshots_api.get_snapshot(name))

    # Creates and registers a new snapshot from the given Image definition.
    #
    # @param params [Daytona::CreateSnapshotParams] Parameters for snapshot creation
    # @return [Daytona::Snapshot] The created snapshot
    #
    # @example
    #   image = Image.debianSlim('3.12').pipInstall('numpy')
    #   params = CreateSnapshotParams.new(name: 'my-snapshot', image: image)
    #   snapshot = daytona.snapshot.create(params) do |chunk|
    #     print chunk
    #   end
    def create(params) # rubocop:disable Metrics/AbcSize, Metrics/MethodLength, Metrics/PerceivedComplexity
      create_snapshot_req = DaytonaApiClient::CreateSnapshot.new(name: params.name)

      if params.image.is_a?(String)
        create_snapshot_req.image_name = params.image
        create_snapshot_req.entrypoint = params.entrypoint
      else
        create_snapshot_req.build_info = DaytonaApiClient::CreateBuildInfo.new(
          context_hashes: self.class.process_image_context(object_storage_api, params.image),
          dockerfile_content: if params.entrypoint
                                params.image.entrypoint(params.entrypoint).dockerfile
                              else
                                params.image.dockerfile
                              end
        )
      end

      if params.resources
        create_snapshot_req.cpu = params.resources.cpu
        create_snapshot_req.gpu = params.resources.gpu
        create_snapshot_req.memory = params.resources.memory
        create_snapshot_req.disk = params.resources.disk
      end

      created_snapshot = snapshots_api.create_snapshot(create_snapshot_req)

      terminal_states = [
        DaytonaApiClient::SnapshotState::ACTIVE,
        DaytonaApiClient::SnapshotState::ERROR,
        DaytonaApiClient::SnapshotState::BUILD_FAILED
      ]
      until terminal_states.include?(created_snapshot.state)
        Sdk.logger.debug(created_snapshot.state)
        sleep(1)
        created_snapshot = snapshots_api.get_snapshot(created_snapshot.id)
      end

      if [DaytonaApiClient::SnapshotState::ERROR, DaytonaApiClient::SnapshotState::BUILD_FAILED].include?(created_snapshot.state)
        raise Sdk::Error, "Failed to create snapshot #{created_snapshot.name}, reason: #{created_snapshot.error_reason}"
      end

      created_snapshot.is_a?(Snapshot) ? created_snapshot : Snapshot.from_dto(created_snapshot)
    end

    # Activate a snapshot
    #
    # @param snapshot [Daytona::Snapshot] The snapshot instance
    # @return [Daytona::Snapshot]
    def activate(snapshot) = Snapshot.from_dto(snapshots_api.activate_snapshot(snapshot.id))

    # Processes the image context by uploading it to object storage
    #
    # @param image [Daytona::Image] The Image instance
    # @return [Array<String>] List of context hashes stored in object storage
    def self.process_image_context(object_storage_api, image) # rubocop:disable Metrics/AbcSize, Metrics/MethodLength
      return [] unless image.context_list && !image.context_list.empty?

      push_access_creds = object_storage_api.get_push_access

      object_storage = ObjectStorage.new(
        endpoint_url: push_access_creds.storage_url,
        aws_access_key_id: push_access_creds.access_key,
        aws_secret_access_key: push_access_creds.secret,
        aws_session_token: push_access_creds.session_token,
        bucket_name: push_access_creds.bucket
      )

      image.context_list.map do |context|
        object_storage.upload(
          context.source_path,
          push_access_creds.organization_id,
          context.archive_path
        )
      end
    end

    private

    # @return [DaytonaApiClient::SnapshotsApi] The snapshots API client
    attr_reader :snapshots_api

    # @return [DaytonaApiClient::ObjectStorageApi, nil] The object storage API client
    attr_reader :object_storage_api

    # Starts log streaming for snapshot creation
    #
    # @param snapshot_id [String] The snapshot ID
    # @param on_logs [Proc] Callback function for logs
    # @param log_terminal_states [Array] States that should terminate log streaming
    # @return [Thread] The log streaming thread
    def start_log_streaming(snapshot_id, on_logs, log_terminal_states) # rubocop:disable Metrics/MethodLength
      Thread.new do
        _, url, = snapshots_api._get_snapshot_build_logs_serialize(
          id: snapshot_id,
          follow: true,
          x_daytona_organization_id: nil,
          _request_auth: nil,
          _content_type: nil,
          _headers: nil,
          _host_index: nil
        )

        should_terminate = lambda do
          latest_snapshot = snapshots_api.get_snapshot(snapshot_id)
          log_terminal_states.include?(latest_snapshot.state)
        end

        process_streaming_response(url, on_logs, should_terminate)
      rescue StandardError => e
        on_logs.call("Error in log streaming: #{e.message}")
      end
    end

    # Processes streaming response from the API
    #
    # @param url [String] The streaming URL
    # @param on_logs [Proc] Callback function for logs
    # @param should_terminate [Proc] Function to check if streaming should terminate
    def process_streaming_response(url, on_logs, should_terminate) # rubocop:disable Metrics/AbcSize, Metrics/MethodLength
      require 'net/http'
      require 'uri'

      uri = URI(url)
      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == 'https') do |http|
        request = Net::HTTP::Get.new(uri)
        request['Accept'] = 'text/plain'

        http.request(request) do |response|
          response.read_body do |chunk|
            on_logs.call(chunk.rstrip)
            break if should_terminate.call
          end
        end
      end
    rescue StandardErorr => e
      on_logs.call("Error processing streaming response: #{e.message}")
    end
  end
end
