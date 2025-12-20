# Recon API

Recon API is a Rails application that provides a simple way to scrape web content, generate embeddings, and perform similarity searches. It's designed to be a flexible and extensible platform for building search and recommendation systems.

## Getting Started

To get started with Recon API, you'll need to have the following installed:

*   Ruby 3.3.0 or later
*   PostgreSQL 12 or later

Please obtain the project files through the designated private repository access. Once you have the project files, navigate to the project directory and run the setup script:

```bash
./bin/setup
```

This will install the required gems, create the database, and run the migrations.

## Usage

To use Recon API, you can send a POST request to the `/api/v1/scrape` endpoint with a JSON payload containing the URL you want to scrape:

```bash
curl -X POST -H "Content-Type: application/json" -d '{"url": "https://example.com"}' http://localhost:3000/api/v1/scrape
```

This will return a JSON response with the scraped content and the generated embeddings.

## Development

To run the test suite, you can use the following command:

```bash
rails test
```

To run the linter, you can use the following command:

```bash
rubocop
```

To run the security scanner, you can use the following command:

```bash
brakeman
```
