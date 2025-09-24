# frozen_string_literal: true

RSpec.describe Daytona::LspServer do
  include TestHelpers

  describe '#start' do
    subject(:lsp_server) do
      described_class.new(
        language_id: Daytona::LspServer::Language::PYTHON,
        path_to_project: 'workspace/project',
        sandbox_id: '0xff',
        toolbox_api: daytona.toolbox_api
      )
    end

    let(:daytona) { Daytona::Daytona.new }

    it 'starts lsp server' do
      stub = stub_request(:post, 'https://app.daytona.io/api/toolbox/0xff/toolbox/lsp/start')
             .with(body: JSON.dump(languageId: :python, pathToProject: 'workspace/project'))

      lsp_server.start

      expect(stub).to have_been_requested
    end
  end

  describe '#stop' do
    subject(:lsp_server) do
      described_class.new(
        language_id: Daytona::LspServer::Language::PYTHON,
        path_to_project: 'workspace/project',
        sandbox_id: '0xff',
        toolbox_api: daytona.toolbox_api
      )
    end

    let(:daytona) { Daytona::Daytona.new }

    it 'stops lsp server' do
      stub = stub_request(:post, 'https://app.daytona.io/api/toolbox/0xff/toolbox/lsp/stop')
             .with(body: JSON.dump(languageId: :python, pathToProject: 'workspace/project'))

      lsp_server.stop

      expect(stub).to have_been_requested
    end
  end
end
