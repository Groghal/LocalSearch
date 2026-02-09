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
    -   **`./data/searxng/limiter.toml`**: Essential for bot detection. Supports custom **Trusted Proxies** and **IP Whitelisting** if running behind a reverse proxy (e.g., Nginx, Traefik).

3.  **Project Identity**:
    The stack is named **`local_search`**. This affects the default network naming and container identification.

4.  **Start the Stack**:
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

## Advanced Configuration

The `.env` file contains several advanced settings for custom environments like TrueNAS or low-resource systems.

### 🌐 Network Configuration
- **`NETWORK_NAME`**: Set a custom name for the Docker network (default: `local_search`).
- **`NETWORK_EXTERNAL`**: Set to `true` if you want the stack to join an existing Docker network instead of creating a new one.

### 🔌 Proxy Configuration
If your environment requires a proxy for internet access, you can configure it in `.env`:
- **`HTTP_PROXY` / `HTTPS_PROXY`**: Standard variables for outgoing traffic.
- **`NO_PROXY`**: Ensures internal services (Redis, Postgres, etc.) communicate directly. Default is pre-configured for stack services.

### ⚙️ Resource Optimization (NAS/TrueNAS)
If you encounter errors like *"Can't accept connection due to RAM/CPU load"*, you can tune the following in your `.env`:
- **`MAX_CPU` / `MAX_RAM`**: Percentage thresholds for resource monitoring (default: 90).
- **`CONNECTION_MONITOR_INTERVAL`**: How often the API checks system load (default: 5000ms).
- **Concurrency**: Lowering `NUM_WORKERS_PER_QUEUE` and `MAX_CONCURRENT_JOBS` (recommended: 2) will significantly reduce the resource footprint.

## Services

- **Firecrawl API**: `http://localhost:3002`
- **SearXNG**: `http://localhost:8080` (Internal, use `SEARXNG_PORT` to expose if needed)

### 🛡️ Custom Certificate Support
To trust custom CA certificates (e.g., for self-signed proxies):
1.  Place your `.crt` or `.pem` files in the root `certs/` directory.
2.  Run the manual bundling script:
    ```bash
    bash build-certs.sh
    ```
3.  Restart the stack. The containers will automatically mount and trust the generated `ca-bundle.crt`.

> [!WARNING]
> **SSL Verification**: In some environments, you might need to disable SSL verification for SearXNG engine requests by setting `verify: false` in `data/searxng/settings.yml`. **This is a security risk** as it disables protection against Man-in-the-Middle (MitM) attacks for all outgoing search engine traffic. Use this only for debugging or within highly controlled networks.

## Logs

To view real-time logs of the search integration:
```bash
docker logs firecrawl-api -f
```

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
