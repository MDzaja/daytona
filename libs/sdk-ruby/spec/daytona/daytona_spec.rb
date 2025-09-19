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
end
