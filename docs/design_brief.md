# Design Brief: GitHub Event Ingestion Service

## 1. Problem Framing
Build a reliable, unattended service to ingest public `PushEvent` data from GitHub's API, respecting rate limits (60 req/hr) and ensuring data integrity.

## 2. Implementation Decisions & Trade-offs

### Story 1: Ingest GitHub Push Events
- **Architecture:** Orchestrator (`IngestionService`) -> Processor pattern to separate I/O from business logic.
- **Idempotency:** Unique database index on `github_event_id` prevents duplicates.
- **Scheduling:** Scheduled cron every minute maximizes the unauthenticated rate limit (60 req/hr).

### Story 2: Persist Raw and Structured Data
- **Column Naming:**
    - **`data` (jsonb):** Renamed from `payload` to avoid confusion with the nested `payload` object in the GitHub event.
    - **`github_*` Prefix:** External IDs (`github_repository_id`, `github_push_id`) are prefixed to distinguish them from internal foreign keys.
    - **Git Terms:** `ref`, `head`, `before` remain unprefixed as they are universal Git concepts.
- **Resilience (Nullability):** Structured columns are **nullable**. We depend on an external API; if a field is missing, we persist the record with raw `data` rather than rejecting it to prevent data loss.

### Story 3: Enrich Push Events
- **Normalization & Redundancy:**
    - **Decision:** `github_repository_id` is retained on `push_events` despite the new `repositories` table.
    - **Rationale:** Decouples ingestion from enrichment. If enrichment fails, events remain queryable by external ID. It also optimizes high-volume queries by avoiding joins.
- **Table Naming:**
    - **Decision:** Used simple names (`actors`, `repositories`) over namespaced ones (`github_actors`).
    - **Rationale:** Context is strictly GitHub. In a multi-source system, we would namespace these to prevent collisions.
- **Refactoring (Rule of Three):**
    - **Decision:** Refactored `EnrichmentService` to a shared pattern immediately (2 instances) rather than waiting for a 3rd.
    - **Rationale:** The logic for actors and repositories was structurally identical. Early abstraction improved clarity and testability without premature coupling.
- **Deduplication (Find-or-Fetch):**
    - **Decision:** The enrichment service queries the database for an existing `Actor` or `Repository` by `github_id` before attempting an API request.
    - **Rationale:** Minimizes HTTP requests to satisfy the requirement of avoiding unnecessary repeated fetches, which is critical for operating within rate limits.
- **URL Handling (Addressable):**
    - **Decision:** Added `addressable` gem to parse and normalize URLs before fetching.
    - **Rationale:** The standard Ruby `URI` library is strict and fails on valid GitHub URLs containing brackets (e.g., `...[bot]`). `Addressable` handles these edge cases robustly without manual string manipulation.

### Story 4: Operability and Resilience
- **Rate Limit Handling:**
    - **Decision:** Implemented a `rate_limits` table to store the `reset_at` timestamp provided by the GitHub API upon hitting a `403` limit.
    - **Rationale:** Before making any API request, the `GithubClient` checks this table. If the current time is before the `reset_at` time, the client skips the request and logs that it is waiting. This prevents the service from making useless API calls and spamming logs for an hour, satisfying the "no crash-loop" requirement. The state is automatically cleared on the next successful request.
### Extension D: Testing Strategy
- **Unit Tests:** The core logic of the application is covered by unit tests for the following components:
    - `RateLimit`: Ensures that the rate limiting logic and header parsing work as expected.
    - `GithubClient`: Verifies that API requests are made correctly, and responses are handled correctly.
    - `EnrichmentService`: Confirms that records are enriched by retrieving and storing relevant information, including testing cache hits.
    - `IngestionService`: Verifies the orchestration of fetching events and delegating processing to the PushEventProcessor.
    - `PushEventProcessor`: Validates the data extraction and persistence logic.
- **Integration Tests:** An integration test is used to check the whole operation of this code.
- **Integration tests placement** 
    - The integration test for the GitHub event ingestion pipeline is located in `spec/lib/tasks/github_rake_spec.rb`. While `spec/requests` is the conventional location for integration tests in Rails, I chose to place this test alongside the `github:ingest` rake task because the rake task *is* the primary entry point for the ingestion process, this clearly communicates that the test verifies the entire flow, from the scheduled task to the database persistence. This is something I would have discussed with the team about better placement.
- **Tests purpose**
    - This test strategy aligns with the principles of the test pyramid, which advocates for a large base of unit tests to cover individual components, a smaller suite of integration tests to validate interactions between components, and minimal end-to-end tests.
    - Given the assessment scope, I focused on implementing a comprehensive suite of unit tests and an integration test.

## 4. Future Considerations for High Volume
If processing volume increased significantly (e.g., consuming the full GitHub Firehose), the following optimizations would be applied:
- **Batch Enrichment:** Instead of checking the database for each actor/repository individually (N+1 queries), we would collect all IDs from a batch of events and query existing records in a single database call (`WHERE github_id IN (...)`).
- **Caching Layer:** A distributed cache (Redis) could store the existence of high-frequency actors (like bots) to avoid hitting the database repeatedly for the same entities across different ingestion batches.
- **Asynchronous Processing:** Enrichment could be moved to background jobs (Sidekiq/Solid Queue). This would allow the ingestion to remain fast and real-time, while enrichment happens eventually, throttled independently to respect API limits.