# frozen_string_literal: true

RSpec.describe Daytona::Daytona do
  include TestHelpers

  subject(:daytona) { described_class.new(config) }

  let(:config) { Daytona::Config.new(api_key: 'dtn_0xff') }

  it 'initializes API client default headers' do
    expect(daytona.api_client.default_headers).to include(
      'X-Daytona-Source' => 'ruby-sdk',
      'X-Daytona-SDK-Version' => Daytona::Sdk::VERSION
    )
  end

  it 'initializes API client configuration with the default values' do
    expect(daytona.api_client.config).to have_attributes(
      scheme: 'https',
      host: 'app.daytona.io',
      base_path: '/api',
      access_token_getter: be_a(Proc)
    )
  end

  context 'when JWT token is defined' do
    let(:config) { Daytona::Config.new(api_key: nil, jwt_token: 'xxxxx.yyyyy.zzzzz', organization_id: 'abc-def') }

    it 'adds organization header' do
      expect(daytona.api_client.default_headers).to include(
        'X-Daytona-Organization-ID' => 'abc-def'
      )
    end
  end

  context "when config doesn't have API key or JWT token defined" do
    let(:config) { Daytona::Config.new(api_key: nil, jwt_token: nil) }

    it 'fails' do
      expect { daytona }.to raise_error(Daytona::Sdk::Error, 'API key or JWT token is required')
    end
  end

  context "when config uses JWT token but doesn't have organization ID defined" do
    let(:config) { Daytona::Config.new(api_key: nil, jwt_token: 'xxxxx.yyyyy.zzzzz', organization_id: nil) }

    it 'fails' do
      expect { daytona }.to raise_error(Daytona::Sdk::Error, 'Organization ID is required when using JWT token')
    end
  end

  describe '#create' do
    it 'fails if auto_stop_interval is less than zero' do
      expect do
        daytona.create(auto_stop_interval: -1)
      end.to raise_error(Daytona::Sdk::Error, 'auto_stop_interval must be a non-negative integer')
    end

    it 'fails if auto_archive_interval is less than zero' do
      expect do
        daytona.create(auto_archive_interval: -1)
      end.to raise_error(Daytona::Sdk::Error, 'auto_archive_interval must be a non-negative integer')
    end

    it 'adds code toolbox language label' do
      stub = stub_request(:post, 'https://app.daytona.io/api/sandbox')
             .with(body: hash_including(labels: { 'code-toolbox-language' => 'python' }))
             .to_return(body: sandbox_response, status: 200, headers: {})

      daytona.create(language: 'python')
      expect(stub).to have_been_requested
    end

    it 'zero out auto_delete_interval when ephemeral is enabled' do
      stub = stub_request(:post, 'https://app.daytona.io/api/sandbox')
             .with(body: hash_including('autoDeleteInterval' => 0))
             .to_return(body: sandbox_response, status: 200, headers: {})

      daytona.create(ephemeral: true, auto_delete_interval: 5)
      expect(stub).to have_been_requested
    end

    context "when target param isn't provieded" do
      let(:config) { Daytona::Config.new(api_key: 'dtn_0xff', target: 'staging') }

      it 'defaults to configured target' do
        stub = stub_request(:post, 'https://app.daytona.io/api/sandbox')
               .with(body: hash_including('target' => 'staging'))
               .to_return(body: sandbox_response, status: 200, headers: {})

        daytona.create
        expect(stub).to have_been_requested
      end
    end
  end

  describe '#delete' do
    let(:sandbox) do
      Daytona::Sandbox.new(sandbox_dto:, config: daytona.config, sandbox_api: daytona.sandbox_api,
                           toolbox_api: daytona.toolbox_api, code_toolbox: Daytona::SandboxPythonCodeToolbox.new)
    end

    let(:sandbox_dto) { DaytonaApiClient::Sandbox.build_from_hash(sandbox_response_data) }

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

  describe '#get' do
    it 'fetches sandbox by id' do
      stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff')
             .to_return(body: sandbox_response, status: 200, headers: {})

      daytona.get('0xff')
      expect(stub).to have_been_requested
    end
  end

  describe '#find_one' do
    it 'fetches sandbox by id' do
      stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff')
             .to_return(body: sandbox_response, status: 200, headers: {})

      daytona.find_one(id: '0xff')
      expect(stub).to have_been_requested
    end

    it 'finds first sandbox matching labels', :aggregate_failures do
      stub = stub_request(:get, 'https://app.daytona.io/api/sandbox?labels=%7B%22color%22:%22red%22%7D')
             .to_return(body: JSON.dump([sandbox_response_data(id: '0xff'),
                                         sandbox_response_data(id: '0x00')]),
                        status: 200, headers: {})

      sandbox = daytona.find_one(labels: { color: 'red' })
      expect(sandbox).to have_attributes(id: '0xff')
      expect(stub).to have_been_requested
    end

    it 'fails when no sandbox is matching the requested labels', :aggregate_failures do
      labels = { color: 'red' }
      stub = stub_request(:get, 'https://app.daytona.io/api/sandbox?labels=%7B%22color%22:%22red%22%7D')
             .to_return(body: JSON.dump([]), status: 200, headers: {})

      expect do
        daytona.find_one(labels:)
      end.to raise_error(Daytona::Sdk::Error, "No sandbox found with labels #{labels}")
      expect(stub).to have_been_requested
    end
  end

  describe '#list' do
    it 'lists sandboxes that match the labels' do
      stub = stub_request(:get, 'https://app.daytona.io/api/sandbox?labels=%7B%22color%22:%22red%22%7D')
             .to_return(body: JSON.dump([sandbox_response_data(id: '0xff'),
                                         sandbox_response_data(id: '0x00')]),
                        status: 200, headers: {})

      daytona.find_one(labels: { color: 'red' })
      expect(stub).to have_been_requested
    end
  end

  describe '#start' do
    let(:sandbox) do
      Daytona::Sandbox.new(sandbox_dto:, config: daytona.config, sandbox_api: daytona.sandbox_api,
                           toolbox_api: daytona.toolbox_api, code_toolbox: Daytona::SandboxPythonCodeToolbox)
    end

    let(:sandbox_dto) { DaytonaApiClient::Sandbox.build_from_hash(sandbox_response_data) }

    it 'performs start request and a data refresh', :aggregate_failures do
      stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/start').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::STARTED),
        status: 200,
        headers: {}
      )

      daytona.start(sandbox)
      expect(sandbox).to have_attributes(state: DaytonaApiClient::SandboxState::STARTED)
      expect(stub).to have_been_requested
    end
  end

  describe '#stop' do
    let(:sandbox) do
      Daytona::Sandbox.new(sandbox_dto:, config: daytona.config, sandbox_api: daytona.sandbox_api,
                           toolbox_api: daytona.toolbox_api, code_toolbox: Daytona::SandboxPythonCodeToolbox.new)
    end

    let(:sandbox_dto) { DaytonaApiClient::Sandbox.build_from_hash(sandbox_response_data) }

    it 'performs stop request and a data refresh', :aggregate_failures do
      stop_stub = stub_request(:post, 'https://app.daytona.io/api/sandbox/0xff/stop')
      refresh_stub = stub_request(:get, 'https://app.daytona.io/api/sandbox/0xff').to_return(
        body: sandbox_response(state: DaytonaApiClient::SandboxState::STOPPED),
        status: 200,
        headers: {}
      )

      daytona.stop(sandbox)
      expect(sandbox).to have_attributes(state: DaytonaApiClient::SandboxState::STOPPED)
      expect(stop_stub).to have_been_requested
      expect(refresh_stub).to have_been_requested
    end
  end
end
