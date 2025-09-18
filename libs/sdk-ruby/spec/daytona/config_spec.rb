# frozen_string_literal: true

RSpec.describe Daytona::Config do
  subject(:config) do
    described_class.new(
      api_key: 'dtn_0xff',
      jwt_token: 'xxxxx.yyyyy.zzzzz',
      api_url: 'http://localhost:9999',
      organization_id: 'abc-def',
      target: 'staging'
    )
  end

  it 'initializes config object' do
    expect(config).to have_attributes(
      api_key: 'dtn_0xff',
      jwt_token: 'xxxxx.yyyyy.zzzzz',
      api_url: 'http://localhost:9999',
      organization_id: 'abc-def',
      target: 'staging'
    )
  end
end
