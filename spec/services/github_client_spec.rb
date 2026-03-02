require 'rails_helper'

RSpec.describe GithubClient do
  subject(:client) { described_class.new }

  let(:rate_limit) { instance_double(RateLimit, limited?: false, reset_at: Time.now.utc, update_from_response: true) }
  let(:http_response) { instance_double(Net::HTTPResponse, body: '{}', code: '200') }
  let(:http_client) { instance_double(Net::HTTP) }

  before do
    allow(RateLimit).to receive(:global).and_return(rate_limit)
    allow(Net::HTTP).to receive(:start).and_yield(http_client)
    allow(http_client).to receive(:request).and_return(http_response)
    allow(http_response).to receive(:is_a?).with(Net::HTTPSuccess).and_return(true)
    
    # Silence logs during tests
    allow(Rails.logger).to receive(:info)
    allow(Rails.logger).to receive(:warn)
    allow(Rails.logger).to receive(:error)
  end

  describe '#fetch_events' do
    context 'when rate limited' do
      before do
        allow(rate_limit).to receive(:limited?).and_return(true)
      end

      it 'returns an empty array' do
        expect(client.fetch_events).to eq([])
      end

      it 'logs an info message' do
        client.fetch_events
        expect(Rails.logger).to have_received(:info).with(/Rate limit is active/)
      end

      it 'does not make an HTTP request' do
        client.fetch_events
        expect(Net::HTTP).not_to have_received(:start)
      end
    end

    context 'when not rate limited' do
      it 'makes a request to the GitHub Events API' do
        client.fetch_events
        expect(Net::HTTP).to have_received(:start).with('api.github.com', 443, use_ssl: true)
      end

      it 'updates the rate limit from the response' do
        client.fetch_events
        expect(rate_limit).to have_received(:update_from_response).with(http_response)
      end

      context 'when response is successful' do
        let(:events_json) { '[{"id": "123"}]' }
        before do
          allow(http_response).to receive(:body).and_return(events_json)
        end

        it 'returns the parsed events' do
          expect(client.fetch_events).to eq([{ 'id' => '123' }])
        end
      end

      context 'when response is not successful' do
        before do
          allow(http_response).to receive(:is_a?).with(Net::HTTPSuccess).and_return(false)
          allow(http_response).to receive(:code).and_return('500')
          allow(http_response).to receive(:message).and_return('Internal Server Error')
        end

        it 'returns an empty array' do
          expect(client.fetch_events).to eq([])
        end

        it 'logs a warning' do
          client.fetch_events
          expect(Rails.logger).to have_received(:warn).with(/GithubClient Failure: 500 Internal Server Error/)
        end
      end

      context 'when an error occurs' do
        before do
          allow(Net::HTTP).to receive(:start).and_raise(StandardError.new('Network error'))
        end

        it 'returns an empty array' do
          expect(client.fetch_events).to eq([])
        end

        it 'logs an error' do
          client.fetch_events
          expect(Rails.logger).to have_received(:error).with(/GithubClient Error: Network error/)
        end
      end
    end
  end

  describe '#fetch_resource' do
    let(:url) { 'https://api.github.com/users/test' }

    context 'when rate limited' do
      before do
        allow(rate_limit).to receive(:limited?).and_return(true)
      end

      it 'returns nil' do
        expect(client.fetch_resource(url)).to be_nil
      end

      it 'does not make an HTTP request' do
        client.fetch_resource(url)
        expect(Net::HTTP).not_to have_received(:start)
      end
    end

    context 'when not rate limited' do
      it 'normalizes the URL' do
        unsafe_url = 'https://api.github.com/users/test[bot]'
        normalized_uri = URI('https://api.github.com/users/test%5Bbot%5D')
        allow(Net::HTTP::Get).to receive(:new).and_call_original
        
        client.fetch_resource(unsafe_url)
        
        expect(Net::HTTP::Get).to have_received(:new).with(normalized_uri)
        expect(Net::HTTP).to have_received(:start).with('api.github.com', 443, use_ssl: true)
      end

      context 'when response is successful' do
        let(:resource_json) { '{"login": "test"}' }
        before do
          allow(http_response).to receive(:body).and_return(resource_json)
        end

        it 'returns the parsed resource' do
          expect(client.fetch_resource(url)).to eq({ 'login' => 'test' })
        end
      end

      context 'when response is not successful' do
        before do
          allow(http_response).to receive(:is_a?).with(Net::HTTPSuccess).and_return(false)
          allow(http_response).to receive(:code).and_return('404')
          allow(http_response).to receive(:message).and_return('Not Found')
        end

        it 'returns nil' do
          expect(client.fetch_resource(url)).to be_nil
        end

        it 'logs an warning' do
          client.fetch_resource(url)
          expect(Rails.logger).to have_received(:warn).with(/GithubClient Failure: 404 Not Found/)
        end
      end

      context 'when an error occurs' do
        before do
          allow(Net::HTTP).to receive(:start).and_raise(StandardError.new('Network error'))
        end

        it 'returns nil' do
          expect(client.fetch_resource(url)).to be_nil
        end

        it 'logs an error' do
          client.fetch_resource(url)
          expect(Rails.logger).to have_received(:error).with(/GithubClient Error: Network error/)
        end
      end
    end
  end
end
