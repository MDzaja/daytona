# frozen_string_literal: true

require 'json'

RSpec.describe Daytona::LspServer do
  include TestHelpers

  subject(:lsp_server) do
    described_class.new(
      language_id: Daytona::LspServer::Language::PYTHON,
      path_to_project: 'workspace/project',
      sandbox_id: '0xff',
      toolbox_api: daytona.toolbox_api
    )
  end

  let(:daytona) { Daytona::Daytona.new }

  describe '#completions' do
    it 'retrieves completions' do
      stub = stub_request(:post, 'https://app.daytona.io/api/toolbox/0xff/toolbox/lsp/completions')
             .with(body: JSON.dump(languageId: :python, pathToProject: 'workspace/project', uri: 'file://lib/main.py',
                                   position: { line: 11, character: 23 }))

      lsp_server.completions(path: 'lib/main.py', position: Daytona::LspServer::Position.new(line: 11, character: 23))
      expect(stub).to have_been_requested
    end
  end

  describe '#did_open' do
    it 'notifies lsp server file has been opened' do
      stub = stub_request(:post, 'https://app.daytona.io/api/toolbox/0xff/toolbox/lsp/did-open')
             .with(body: JSON.dump(languageId: :python, pathToProject: 'workspace/project', uri: 'file://lib/main.py'))

      lsp_server.did_open('lib/main.py')

      expect(stub).to have_been_requested
    end
  end

  describe '#did_close' do
    it 'notifies lsp server file has been closed' do
      stub = stub_request(:post, 'https://app.daytona.io/api/toolbox/0xff/toolbox/lsp/did-close')
             .with(body: JSON.dump(languageId: :python, pathToProject: 'workspace/project', uri: 'file://lib/main.py'))

      lsp_server.did_close('lib/main.py')

      expect(stub).to have_been_requested
    end
  end

  describe '#document_symbols' do
    it 'retrieves symbol information' do
      stub = stub_request(:get, 'https://app.daytona.io/api/toolbox/0xff/toolbox/lsp/document-symbols?languageId=python&pathToProject=workspace/project&uri=file://lib/main.py')
             .to_return(body: JSON.dump([]), headers: {}, status: 200)

      lsp_server.document_symbols('lib/main.py')

      expect(stub).to have_been_requested
    end
  end

  describe '#sandbox_symbols' do
    it 'searches for symbols matching query' do
      stub = stub_request(:get, 'https://app.daytona.io/api/toolbox/0xff/toolbox/lsp/workspace-symbols?languageId=python&pathToProject=workspace/project&query=User')
             .to_return(body: JSON.dump([]), headers: {}, status: 200)

      lsp_server.sandbox_symbols('User')

      expect(stub).to have_been_requested
    end
  end

  describe '#start' do
    it 'starts lsp server' do
      stub = stub_request(:post, 'https://app.daytona.io/api/toolbox/0xff/toolbox/lsp/start')
             .with(body: JSON.dump(languageId: :python, pathToProject: 'workspace/project'))

      lsp_server.start

      expect(stub).to have_been_requested
    end
  end

  describe '#stop' do
    it 'stops lsp server' do
      stub = stub_request(:post, 'https://app.daytona.io/api/toolbox/0xff/toolbox/lsp/stop')
             .with(body: JSON.dump(languageId: :python, pathToProject: 'workspace/project'))

      lsp_server.stop

      expect(stub).to have_been_requested
    end
  end
end
