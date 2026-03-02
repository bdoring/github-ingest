module Github
  # Orchestrates the ingestion process by fetching events and delegating
  # them to the appropriate processor based on event type.
  class IngestionService
    # A routing map to connect event types to their dedicated processor classes.
    PROCESSORS = {
      'PushEvent' => 'Github::Processors::PushEventProcessor'
    }.freeze

    def initialize(client: GithubClient.new)
      @client = client
    end

    def call
      # Fetches a batch of events and processes each one.
      events = @client.fetch_events
      Rails.logger.info("IngestionService: Fetched #{events.size} events")

      events.each do |payload|
        process_event(payload)
      end
    end

    private

    # Determines which processor to use for a given event payload.
    def process_event(payload)
      processor_class_name = PROCESSORS[payload['type']]
      return unless processor_class_name

      Rails.logger.info("IngestionService: Processing event #{payload['id']} of type #{payload['type']} with processor #{processor_class_name}")
      processor_class = processor_class_name.constantize
      processor_class.new.call(payload)
    rescue NameError
      # This will catch errors if the string in PROCESSORS doesn't correspond to a real class.
      Rails.logger.warn("IngestionService: Unknown processor '#{processor_class_name}' for event type '#{payload['type']}'")
    end
  end
end
