namespace :github do
  desc 'Ingests the latest public events from GitHub'
  # This task serves as the main entry point for the ingestion process.
  task ingest: :environment do
    # Ensure logs are output to the console
    Rails.logger = Logger.new(STDOUT)

    puts 'Starting GitHub event ingestion...'

    Github::IngestionService.new.call

    puts 'GitHub event ingestion finished.'
  end
end
