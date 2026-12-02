# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Hyrax::DownloadsController, type: :controller do
  routes { Hyrax::Engine.routes }

  let(:fixture) { Hyrax::Engine.root.join('spec/fixtures/image.png') }
  let(:file_set) { FactoryBot.valkyrie_create(:hyrax_file_set, :public) }
  let(:stored) do
    Valkyrie::StorageAdapter.find(:test_disk).upload(file: File.open(fixture, 'rb'), original_filename: 'image.png', resource: file_set)
  end
  let(:file_metadata) do
    Hyrax::FileMetadata.new(file_identifier: stored.id, mime_type: 'image/png', original_filename: 'image.png',
                            size: [File.size(fixture)], updated_at: Time.current)
  end

  before do
    FactoryBot.valkyrie_create(:generic_work_resource, :public, members: [file_set])
    allow(controller).to receive(:find_file_metadata).and_return(file_metadata)
  end

  context 'when the file is streamed from storage' do
    let(:stream_file) { Valkyrie::StorageAdapter::StreamFile.new(id: 'shrine://fs/abc', io: File.open(fixture, 'rb')) }

    it 'deletes the tmpdir copy when the server closes the body' do
      allow(Valkyrie::StorageAdapter).to receive(:find_by).and_return(stream_file)
      get :show, params: { id: file_set.id.to_s }
      copy = stream_file.disk_path.to_s

      expect(response).to be_successful
      expect(response.stream.to_path.to_s).to eq copy
      expect(File).to exist(copy)

      response.stream.close
      expect(File).not_to exist(copy)
    end

    it 'still closes the body when the copy was already swept away mid-download' do
      allow(Valkyrie::StorageAdapter).to receive(:find_by).and_return(stream_file)
      get :show, params: { id: file_set.id.to_s }
      File.delete(stream_file.disk_path)

      expect { response.stream.close }.not_to raise_error
    end
  end

  describe 'sending a file other than the stream file copy' do
    let(:stream_file) { Valkyrie::StorageAdapter::StreamFile.new(id: 'shrine://fs/abc', io: File.open(fixture, 'rb')) }
    let(:sandbox) { Dir.mktmpdir('downloads-spec') }

    before do
      controller.set_response!(ActionDispatch::TestResponse.new)
      controller.instance_variable_set(:@valkyrie_stream_file, stream_file)
    end

    after do
      stream_file.close
      FileUtils.rm_rf(sandbox)
    end

    it 'leaves the body alone for another file in the temp directory' do
      other = File.join(Dir.tmpdir, "other-#{SecureRandom.uuid}.png").tap { |path| FileUtils.cp(fixture, path) }
      controller.send(:send_file, other)

      expect(controller.response.stream).not_to be_a(Rack::BodyProxy)
    ensure
      FileUtils.rm_f(other)
    end

    it 'leaves the body alone when the copy is not in the current temp directory' do
      copy = stream_file.disk_path.to_s
      allow(Dir).to receive(:tmpdir).and_return(sandbox)
      controller.send(:send_file, copy)

      expect(controller.response.stream).not_to be_a(Rack::BodyProxy)
    end
  end

  context 'when the file is on disk storage' do
    it 'leaves the stored file alone' do
      get :show, params: { id: file_set.id.to_s }

      expect(response).to be_successful
      expect(response.stream.to_path.to_s).to eq stored.disk_path.to_s
      expect(response.stream).not_to be_a(Rack::BodyProxy)
      expect(File).to exist(stored.disk_path)
    end
  end
end
