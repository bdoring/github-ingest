# StrongMind GitHub Ingest

A Rails API application that ingests GitHub Push events, persists them to a PostgreSQL database, and allows for future enrichment and analysis.

## Prerequisites

* Ruby 3.x
* PostgreSQL: Ensure your local PostgreSQL server is running. If using [Postgres.app](https://postgresapp.com/), open the application to start the server.
* Bundler

## Setup

1.  **Install dependencies:**
    ```bash
    bundle install
    ```

2.  **Setup the database:**
    ```bash
    bin/rails db:setup
    ```

## Ingestion

### Manual Ingestion

To run a single ingestion cycle (fetch events, filter for PushEvents, and persist):

```bash
bin/rails github:ingest
```

This command will output logs to STDOUT showing the number of events fetched and persisted.

### Scheduled Ingestion (Cron)

This application uses the `whenever` gem to manage cron jobs. The ingestion task is configured to run every minute to maximize the unauthenticated GitHub API rate limit (60 requests/hour).

**To update your crontab and start the schedule:**

```bash
bundle exec whenever --update-crontab
```

**To clear your crontab (stop the schedule):**

```bash
bundle exec whenever --clear-crontab
```

**To verify the job is running:**

You can tail the cron log file (you may need to wait up to 60 seconds for the next run):

```bash
tail -f log/cron.log
```

## Verification

You can verify that events are being persisted by checking the logs or querying the database.

**Check the database:**

```bash
bin/rails console
```

```ruby
PushEvent.count
PushEvent.last
```

### Inspect with a GUI Client

You can also connect to the `strongmind_github_ingest_development` database using a GUI client like Postico to browse the `push_events` table directly.

### Running tests
This project uses RSpec for unit and integration testing.

#### Run the full suite
```bash
bundle exec rspec
```

#### Run a specific test file
```bash
bundle exec rspec spec/path/to/your_spec.rb
```
