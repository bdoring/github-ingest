require 'rails_helper'
require 'rake'

# Load the Rakefile
Rails.application.load_tasks

RSpec.describe 'github:ingest', type: :task do
  include ActiveJob::TestHelper
  before do
    # Load the Rake environment
    Rake::Task.define_task(:environment)

    # Mock the GithubClient to return a fixture
    github_client = instance_double(GithubClient)
    allow(GithubClient).to receive(:new).and_return(github_client)
    fixture_path = Rails.root.join('spec', 'fixtures', 'github_events.json')
    fixture_content = File.read(fixture_path)
    events = JSON.parse(fixture_content)
    allow(github_client).to receive(:fetch_events).and_return(events)
    allow(github_client).to receive(:fetch_resource).and_return({})
  end

  it 'ingests GitHub events from the fixture and persists them', :aggregate_failures do
    perform_enqueued_jobs do
      expect { Rake::Task['github:ingest'].invoke }.to change(PushEvent, :count).by(1)
    end
  end
end
