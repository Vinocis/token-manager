# Token Manager

A token management system.

## Requirements

- [asdf](https://asdf-vm.com/) - Make sure that you have bot Erlang and Elixir plugins.
- [Docker](https://www.docker.com/)

## Setup

1. Install dependencies

```bash
asdf install
mix deps.get
```

2. Start the database

```bash
docker compose up -d
```

3. Run migrations

```bash
mix ecto.create && mix ecto.migrate
```

4. Start the server

```bash
mix phx.server
```

## API Endpoints

### Acquire a Token
POST /api/tokens/acquire
Request:
```json
{ "user_id": "<uuid>" }
```

Response `201`:
```json
{
  "token_id": "<uuid>",
  "user_id": "<uuid>"
}
```

### List all tokens
GET /api/tokens
Response `200`:
```json
{
  "tokens": [
    { "id": "<uuid>", "status": "available" },
    { "id": "<uuid>", "status": "allocated" }
  ]
}
```

### Get a specific token
GET /api/tokens/:id
Response `200` (token allocated):
```json
{
  "token": { "id": "<uuid>", "status": "allocated" },
  "user": { "user_id": "<uuid>" }
}
```

Response `200` (token available):
```json
{
  "token": { "id": "<uuid>", "status": "available" },
  "history": [
    {
      "user_id": "<uuid>",
      "started_at": "2026-05-25T00:00:00Z",
      "released_at": "2026-05-25T00:02:00Z"
    }
  ]
}
```

### List allocation history for a token
GET /api/tokens/:id/allocations
Response `200`:
```json
{
  "allocations": [
    {
      "user_id": "<uuid>",
      "started_at": "2026-05-25T00:00:00Z",
      "released_at": "2026-05-25T00:02:00Z"
    }
  ]
}
```

### Clear all active tokens
PATCH /api/tokens/active
Response `204`
