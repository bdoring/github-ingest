require 'rails_helper'

RSpec.describe Github::IngestionService do
  subject(:ingestion_service) { described_class.new(client: client) }

  let(:client) { instance_double(GithubClient) }
  let(:push_event_processor) { instance_double(Github::Processors::PushEventProcessor) }

  before do
    allow(client).to receive(:fetch_events).and_return([])
    allow(push_event_processor).to receive(:call)
    allow(Github::Processors::PushEventProcessor).to receive(:new).and_return(push_event_processor)

    # Silence logs during tests
    allow(Rails.logger).to receive(:info)
    allow(Rails.logger).to receive(:warn)
    allow(Rails.logger).to receive(:error)
  end

  describe '#call' do
    it 'fetches events from the GithubClient' do
      ingestion_service.call
      expect(client).to have_received(:fetch_events)
    end

    context 'when there are events' do
      let(:events) { [{ 'id' => '123', 'type' => 'PushEvent' }, { 'id' => '456', 'type' => 'PushEvent' }] }
      before do
        allow(client).to receive(:fetch_events).and_return(events)
      end

      it 'processes each event with the appropriate processor' do
        ingestion_service.call

        events.each do |event|
          expect(push_event_processor).to have_received(:call).with(event)
        end
      end

      it 'logs the number of events fetched' do
        ingestion_service.call
        expect(Rails.logger).to have_received(:info).with("IngestionService: Fetched 2 events")
      end
    end

    context 'when there are no events' do
      let(:events) { [] }
      before do
        allow(client).to receive(:fetch_events).and_return(events)
      end

      it 'does not call any processor' do
        expect(push_event_processor).to_not receive(:call)
        ingestion_service.call
      end
    end
  end
end
