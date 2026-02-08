# Firecrawl + SearXNG Local Stack

This project provides a pre-configured, self-hosted integration of **Firecrawl** (Web Scraper) and **SearXNG** (Metasearch Engine), designed for ease of use, stability, and data persistence.

## Features

- **Full Integration**: Firecrawl is pre-configured to use SearXNG as its search provider.
- **Data Persistence**: All databases (Postgres, Redis), job queues (RabbitMQ), and local data are persisted to `./data`.
- **Management Scripts**: Includes `manage.sh` for safe backups, updates, and migration.
- **Production Ready**: Includes rate limiting adjustments, error handling, and health checks.

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/)
- [Docker Compose](https://docs.docker.com/compose/install/)
- [Docker](https://docs.docker.com/get-docker/)
- [Docker Compose](https://docs.docker.com/compose/install/)

## Getting Started

1.  **Configure Environment**:
    Copy the example environment file and edit it with your secrets.
    ```bash
    cp .env.example .env
    # Edit .env and set secure passwords and keys!
    ```

2.  **Required Configuration Files**:
    Before starting the stack, ensure the following files exist in the `./data` directory. The stack includes a guard that will prevent startup if `nuq.sql` is missing.

    -   **`./data/nuq.sql`**: Essential for initializing the PostgreSQL database schema.
    -   **`./data/searxng/settings.yml`**: SearXNG configuration.
    -   **`./data/searxng/limiter.toml`**: Essential for bot detection and limiter settings.

3.  **Start the Stack**:
    ```bash
    docker-compose up -d
    ```

## Testing

You can verify the entire search and scrape pipeline using the provided integration script:

```bash
# Ensure the stack is running first
bash integration-test.sh
```
This script validates:
- Service health (Firecrawl & SearXNG)
- Search functionality
- Scraping and parsing accuracy
- Performance metrics (startup and response times)


## Management

We provide a `manage.sh` script to simplify common tasks.

### Backup
Creates a zip backup of your `./data` directory (databases, configurations) and `.env` file to `./backups`.
```bash
bash manage.sh backup
```

### Update
Safely updates the stack by:
1.  Creating a backup.
2.  Pulling the latest Docker images.
3.  Recreating containers.
4.  Cleaning up old images.
```bash
bash manage.sh update
```

### migration / Export
Creates a full archive including project files and data, ready to be moved to another server (e.g., TrueNAS).
```bash
bash manage.sh export
```

## Services

- **Firecrawl API**: `http://localhost:3002`
- **SearXNG**: `http://localhost:8080` (Running internally, not exposed publicly by default unless configured)

## Logs

To view real-time logs of the search integration:
```bash
docker logs firecrawl-searxng -f
```

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
