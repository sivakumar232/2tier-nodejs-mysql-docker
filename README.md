# 2-Tier App — Dockerized

A simple **Node.js (Express) + MySQL** app, containerized with Docker.

---

## What is this project?

This app has two parts:

- **Node.js** → handles the API (backend)
- **MySQL** → stores the data (database)

Instead of installing Node and MySQL directly on your machine, we run both inside **Docker containers** — isolated, portable, and consistent across any machine.

---

## Project Structure

```
express-app/
├── src/               # Node.js app source code
├── mysql-data/        # MySQL data lives here (on your machine)
├── Dockerfile         # Instructions to build the Node.js image
├── docker-compose.yml # Run both Node + MySQL together
└── .dockerignore      # Files to skip when building the image
```

---

## The Dockerfile — Building the Node.js Image

The `Dockerfile` tells Docker **how to package our Node.js app** into an image.

```dockerfile
FROM node:22-bookworm-slim        # Start from an official Node.js base image

WORKDIR /app                      # All commands will run inside /app

COPY /src/package*.json ./        # Copy dependency list first
RUN npm ci                        # Install dependencies

COPY . .                          # Copy the rest of the app

EXPOSE 3000                       # Tell Docker this app uses port 3000

ENTRYPOINT ["node", "src/server.js"]  # Command to start the app
```

**Why copy `package.json` first before the rest?**
Docker builds in layers. If you copy `package.json` first and run `npm ci`, Docker caches that layer. Next time you build, if you only changed your app code — Docker skips re-installing all packages. **Faster builds.**

---

## The Network — How containers talk to each other

By default, containers are isolated. They **can't talk to each other** unless they are on the same network.

We created a custom network called `2tier-network`:

```bash
docker network create 2tier-network
```

Both the Node.js and MySQL containers are connected to this network. This allows Node.js to reach MySQL simply by using `mysql` as the hostname (the service name) — no IP addresses needed.

```yaml
# In docker-compose.yml
networks:
  - 2tier-network
```

> Without a shared network → Node.js cannot find MySQL → app crashes.

---

## The Volume — Keeping MySQL data safe

Containers are **temporary**. When you stop or delete a MySQL container, all your data is gone.

To fix this, we **mount a folder from your machine** into the container:

```yaml
volumes:
  - ./mysql-data:/var/lib/mysql
```

This means:
- MySQL writes data inside the container at `/var/lib/mysql`
- That data is **actually stored** in the `./mysql-data` folder on your machine
- Even if the container is deleted → the data stays

> Without a volume → every restart = empty database.

---

## Two Ways to Run This App

### Way 1 — Using Dockerfile only (manual)

Run the containers yourself, step by step.

**Step 1: Create the network**
```bash
docker network create 2tier-network
```

**Step 2: Start MySQL**
```bash
docker run -d \
  --name mysql-container \
  --network 2tier-network \
  -e MYSQL_ROOT_PASSWORD=rfk7znn9sc \
  -e MYSQL_DATABASE=dockerdb \
  -e MYSQL_USER=admin \
  -e MYSQL_PASSWORD=admin \
  -v $(pwd)/mysql-data:/var/lib/mysql \
  -p 3307:3306 \
  mysql:latest
```

**Step 3: Build the Node.js image**
```bash
docker build -t nodejs-app .
```

**Step 4: Start the Node.js container**
```bash
docker run -d \
  --name nodejs-container \
  --network 2tier-network \
  -e PORT=3000 \
  -e DB_HOST=mysql \
  -e DB_USER=root \
  -e DB_PASSWORD=rfk7znn9sc \
  -e DB_NAME=dockerdb \
  -p 5000:3000 \
  nodejs-app
```

App is now running at → `http://localhost:5000`

---

### Way 2 — Using Docker Compose (recommended)

Docker Compose does everything in **one command**.

**Step 1: Create the network** (only needed once)
```bash
docker network create 2tier-network
```

**Step 2: Start everything**
```bash
docker compose up -d
```

That's it. Compose reads `docker-compose.yml` and:
- Builds the Node.js image
- Pulls the MySQL image
- Creates both containers
- Connects them to the network
- Mounts the volume

App is now running at → `http://localhost:5000`

**To stop everything:**
```bash
docker compose down
```

---

## Key Concepts — Quick Summary

| Concept | What it does | Why we need it |
|---|---|---|
| `Dockerfile` | Defines how to build the Node.js image | So we can package the app |
| `Network` | Lets containers communicate | Node.js needs to reach MySQL |
| `Volume` | Saves MySQL data to your machine | So data survives container restarts |
| `docker compose` | Runs everything with one command | Easier than running each container manually |
| `depends_on` | Waits for MySQL to be healthy before starting Node | Avoids startup crashes |

---

## Useful Commands

```bash
# See running containers
docker ps

# See logs
docker compose logs -f

# Stop everything
docker compose down

# Stop and delete volumes too
docker compose down -v
```
