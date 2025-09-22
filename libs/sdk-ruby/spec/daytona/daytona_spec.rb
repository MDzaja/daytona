# frozen_string_literal: true

RSpec.describe Daytona::Daytona do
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

  # @return [String]
  def sandbox_response
    JSON.dump(id: '0xff', organizationId: '1', user: 'daytona', env: {}, labels: {}, public: false,
              networkBlockAll: false, target: 'dev', cpu: 1.0, gpu: 1.0, memory: 1.0, disk: 1.0)
  end
end
