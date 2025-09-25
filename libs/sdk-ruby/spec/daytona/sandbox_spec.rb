# frozen_string_literal: true

RSpec.describe Daytona::Sandbox do
  include TestHelpers

  subject(:sandbox) do
    described_class.new(sandbox_dto:, config: daytona.config, sandbox_api: daytona.sandbox_api,
                        toolbox_api: daytona.toolbox_api, code_toolbox: Daytona::SandboxPythonCodeToolbox.new)
  end

  let(:sandbox_dto) { DaytonaApiClient::Sandbox.build_from_hash(sandbox_response_data) }

  let(:daytona) { Daytona::Daytona.new }

  describe '#delete' do
    it 'performs delete request and refreshes data', :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      updated_at = Time.now.to_s
      del_stub = stub_request(:delete, 'https://app.daytona.io/api/sandbox/0xff?force=true')
      get_stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff').to_return(
        body: sandbox_response(
          updatedAt: updated_at,
          state: DaytonaApiClient::SandboxState::DESTROYING
        ),
        status: 200,
        headers: {}
      )
      sandbox.delete

      expect(del_stub).to have_been_requested
      expect(get_stub).to have_been_requested

      expect(sandbox).to have_attributes(
        updated_at:,
        state: DaytonaApiClient::SandboxState::DESTROYING
      )
    end
  end

  describe '#start' do
    it 'performs start request and a data refresh', :aggregate_failures do
      stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/start').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::STARTED),
        status: 200,
        headers: {}
      )

      sandbox.start
      expect(sandbox).to have_attributes(state: DaytonaApiClient::SandboxState::STARTED)
      expect(stub).to have_been_requested
    end

    it 'fails when sandbox encounters an error state', :aggregate_failures do
      start_stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/start').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::ERROR),
        status: 200,
        headers: {}
      )

      expect do
        sandbox.start
      end.to raise_error(Daytona::Sdk::Error, 'Sandbox 0xff failed to start with state: error, error reason: ')
      expect(start_stub).to have_been_requested
    end

    it 'fails when sandbox encounters a build failed state', :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      start_stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/start').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::RESTORING),
        status: 200,
        headers: {}
      )
      refresh_stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::BUILD_FAILED),
        status: 200,
        headers: {}
      )

      expect do
        sandbox.start
      end.to raise_error(Daytona::Sdk::Error, 'Sandbox 0xff failed to start with state: build_failed, error reason: ')
      expect(start_stub).to have_been_requested
      expect(refresh_stub).to have_been_requested
    end

    it 'waits for sandbox to be ready', :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      start_stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/start').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::RESTORING),
        status: 200,
        headers: {}
      )
      first_refresh_stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::RESTORING),
        status: 200,
        headers: {}
      )
      second_refresh_stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::STARTED),
        status: 200,
        headers: {}
      )

      sandbox.start
      expect(sandbox).to have_attributes(state: DaytonaApiClient::SandboxState::STARTED)
      expect(start_stub).to have_been_requested
      expect(first_refresh_stub).to have_been_requested
      expect(second_refresh_stub).to have_been_requested
    end
  end

  describe '#stop' do
    it 'performs stop request and a data refresh', :aggregate_failures do
      stop_stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/stop')
      refresh_stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::STOPPED),
        status: 200,
        headers: {}
      )

      sandbox.stop
      expect(sandbox).to have_attributes(state: DaytonaApiClient::SandboxState::STOPPED)
      expect(stop_stub).to have_been_requested
      expect(refresh_stub).to have_been_requested
    end

    it 'fails when sandbox encounters an error state', :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      stop_stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/stop')
      refresh_stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::ERROR),
        status: 200,
        headers: {}
      )

      expect do
        sandbox.stop
      end.to raise_error(Daytona::Sdk::Error, 'Sandbox 0xff failed to stop with state: error, error reason: ')
      expect(stop_stub).to have_been_requested
      expect(refresh_stub).to have_been_requested
    end

    it 'fails when sandbox encounters a build failed state', :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      stop_stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/stop')
      refresh_stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::BUILD_FAILED),
        status: 200,
        headers: {}
      )

      expect do
        sandbox.stop
      end.to raise_error(Daytona::Sdk::Error, 'Sandbox 0xff failed to stop with state: build_failed, error reason: ')
      expect(stop_stub).to have_been_requested
      expect(refresh_stub).to have_been_requested
    end

    it 'waits for sandbox to be stopped', :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      stop_stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/stop')
      first_refresh_stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::STOPPING),
        status: 200,
        headers: {}
      )
      second_refresh_stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::STOPPED),
        status: 200,
        headers: {}
      )

      sandbox.stop
      expect(sandbox).to have_attributes(state: DaytonaApiClient::SandboxState::STOPPED)
      expect(stop_stub).to have_been_requested
      expect(first_refresh_stub).to have_been_requested
      expect(second_refresh_stub).to have_been_requested
    end
  end

  describe '#refresh' do
    it 'fetches the data from API', :aggregate_failures do
      updated_at = Time.now.to_s
      stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff').to_return(
        body: sandbox_response(updatedAt: updated_at),
        status: 200,
        headers: {}
      )

      sandbox.refresh

      expect(sandbox).to have_attributes(updated_at:)
      expect(stub).to have_been_requested
    end
  end

  describe '#labels=' do
    it 'replaces labels', :aggregate_failures do
      labels = { 'color' => 'red' }
      stub = stub_request(:put, 'https://app.daytona.io/api/sandbox/0xff/labels').to_return(
        body: sandbox_response(labels:),
        status: 200,
        headers: {}
      )

      sandbox.labels = labels

      expect(sandbox.labels).to eq(labels)
      expect(stub).to have_been_requested
    end
  end

  describe '#archive' do
    it 'performs archive request and data refresh', :aggregate_failures do
      archive_stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/archive')
      refresh_stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::ARCHIVING),
        headers: {},
        status: 200
      )

      sandbox.archive

      expect(sandbox).to have_attributes(state: DaytonaApiClient::SandboxState::ARCHIVING)
      expect(archive_stub).to have_been_requested
      expect(refresh_stub).to have_been_requested
    end
  end

  describe 'auto_stop_interval=' do
    it 'sets auto stop interval', :aggregate_failures do
      stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/autostop/10')

      sandbox.auto_stop_interval = 10

      expect(sandbox).to have_attributes(auto_stop_interval: 10)
      expect(stub).to have_been_requested
    end

    it 'fails when interval is negative', :aggregate_failures do
      expect do
        sandbox.auto_stop_interval = -1
      end.to raise_error(Daytona::Sdk::Error, 'Auto-stop interval must be a non-negative integer')
    end
  end

  describe 'auto_archive_interval=' do
    it 'sets auto archive interval', :aggregate_failures do
      stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/autoarchive/10')

      sandbox.auto_archive_interval = 10

      expect(sandbox).to have_attributes(auto_archive_interval: 10)
      expect(stub).to have_been_requested
    end

    it 'fails when interval is negative', :aggregate_failures do
      expect do
        sandbox.auto_archive_interval = -1
      end.to raise_error(Daytona::Sdk::Error, 'Auto-archive interval must be a non-negative integer')
    end
  end

  describe 'auto_delete_interval=' do
    it 'sets auto delete interval', :aggregate_failures do
      stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/autodelete/10')

      sandbox.auto_delete_interval = 10

      expect(sandbox).to have_attributes(auto_delete_interval: 10)
      expect(stub).to have_been_requested
    end

    it 'fails when interval is negative', :aggregate_failures do
      expect do
        sandbox.auto_delete_interval = -1
      end.to raise_error(Daytona::Sdk::Error, 'Auto-delete interval must be a non-negative integer')
    end
  end

  describe '#preview_url' do
    it 'retreives preview URL', :aggregate_failures do
      stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff/ports/3000/preview-url').to_return(
        body: port_preview_response,
        headers: {},
        status: 200
      )

      preview_url = sandbox.preview_url(3000)

      expect(preview_url).to have_attributes(url: 'https://3000-sandbox-0xff.proxy.daytona.works', token: 'tkn_0xff')
      expect(stub).to have_been_requested
    end
  end

  describe '#create_ssh_access' do
    it 'creates ssh access', :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      now = Time.now.round
      expires_at = now + (10 * 60)
      stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/ssh-access?expiresInMinutes=10').to_return(
        body: ssh_access_response(
          id: '0x11', sandboxId: '0xff', token: 'tkn_0xbb', createdAt: now.to_s, updatedAt: now.to_s,
          expiresAt: expires_at.to_s
        ),
        headers: {},
        status: 200
      )

      ssh_access = sandbox.create_ssh_access(10)

      expect(ssh_access).to have_attributes(
        id: '0x11', sandbox_id: '0xff', token: 'tkn_0xbb', created_at: now, updated_at: now, expires_at:
      )
      expect(stub).to have_been_requested
    end
  end

  describe '#revoke_ssh_access' do
    it 'revokes ssh access' do
      stub = stub_request(:delete, 'https://app.daytona.io/api/sandbox/0xff/ssh-access?token=tkn_0xbb')

      sandbox.revoke_ssh_access('tkn_0xbb')

      expect(stub).to have_been_requested
    end
  end

  describe '#validate_ssh_access' do
    it 'validates ssh access', :aggregate_failures do # rubocop:disable RSpec/ExampleLength
      stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/ssh-access/validate?token=tkn_0xbb').to_return(
        body: ssh_access_validation_response(
          valid: true, sandboxId: '0xff', runnerId: '0x33', runnerDomain: 'daytona.works'
        ),
        headers: {},
        status: 200
      )

      ssh_access_validation = sandbox.validate_ssh_access('tkn_0xbb')

      expect(ssh_access_validation).to have_attributes(
        valid: true, sandbox_id: '0xff', runner_id: '0x33', runner_domain: 'daytona.works'
      )
      expect(stub).to have_been_requested
    end
  end

  describe 'create_lsp_server' do
    it 'initializes LSP server instance' do
      lsp_server = sandbox.create_lsp_server(
        language_id: Daytona::LspServer::Language::PYTHON, path_to_project: 'workspace/project'
      )

      expect(lsp_server).to have_attributes(
        language_id: Daytona::LspServer::Language::PYTHON, path_to_project: 'workspace/project', sandbox_id: '0xff'
      )
    end
  end
end
