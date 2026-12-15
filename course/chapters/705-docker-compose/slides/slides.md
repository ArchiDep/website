---
title: Docker Compose
excerpt_separator: <!-- more -->
---

# Docker Compose

Architecture & Deployment <!-- .element: class="subtitle" -->

---

## Docker Compose

<!-- .element: class="hidden" -->

<img class="w-9/10" src="./images/docker-compose.jpg" />

---

## Container isolation

Docker containers are **isolated services**, not VM replacements.

<!-- .element: class="text-3xl" -->

<p class="center">
  <img class="w-3/5" src="./images/docker-isolation.png" />
</p>

---

### One container, one job

<div class="flex justify-center gap-20">
  <img class="w-5/12" src="./images/fat-container.png">
  <img class="w-5/12" src="./images/light-containers.png">
</div>

**Notes:**

Each container should have **only one job**, and delegate the others to other
containers. For example, a web application leaves the storage of its data to a
database, which runs in a container of its own.

Each image then contains only what its own job needs. It is smaller, starts
faster, and is easier to reuse: you can use the official image of your database
as it is. You can also update or restart one container without touching the
others.

---

## Several containers by hand

```bash
$> docker network create blog
$> docker volume create db-data

$> docker run -d --name db --network blog \
     -e POSTGRES_USER=app -e POSTGRES_PASSWORD=$DB_PASSWORD \
     -v db-data:/var/lib/postgresql postgres:18

$> docker build -t blog .

$> docker run -d --name app --network blog \
     -e DATABASE_URL=postgresql://app:$DB_PASSWORD@db:5432/app \
     -p 8080:3000 blog
```

**Notes:**

This is a blog made of only two containers, an application and its database,
started with the commands you already know. You have to run them all, in the
right order, without forgetting an option, and again on every machine where you
want to run the blog.

To change one option, you must remove the container and run the whole command
again. Nothing in your repository says which commands were used.

---

## What is Docker Compose?

<img class="w-7/10" src="./images/multi-container.png" />

**Notes:**

Docker Compose is a tool for defining and running multi-container applications.
You describe the **services, networks and volumes** of your application in one
file, and start them all with one command.

---

## The Compose file

```yml
services:
  app:
    build: .
    depends_on:
      - db
    environment:
      DATABASE_URL: postgresql://app:${DB_PASSWORD}@db:5432/app
    ports:
      - '8080:3000'
    restart: always
  db:
    image: postgres:18
    environment:
      POSTGRES_USER: app
      POSTGRES_PASSWORD: ${DB_PASSWORD}
    restart: always
    volumes:
      - 'db-data:/var/lib/postgresql'
volumes:
  db-data:
```

<!-- .element: class="full-height-code" -->

**Notes:**

This [YAML][yaml] file, named `compose.yml`, describes the same blog. You commit
it to the repository of the application, with its code.

The password is not in the file, since it would then be in the repository.
Compose replaces `${DB_PASSWORD}` with the value of that environment variable,
or with the one in a file named `.env` next to the Compose file, which you do
not commit.

---

### Compose services

A **service** describes how to run one part of the application: its **image**
and its **configuration**.

<div class="grid grid-cols-5 gap-8">
<div class="col-span-3">

```yml
app:
  build: . # image to build
  depends_on: # dependencies
    - db
  environment: # configuration
    DATABASE_URL: postgresql://...
  ports: # published ports
    - '8080:3000'
  restart: always # restart policy
```

</div>
<div class="col-span-2 flex items-center">
  <img src="./images/docker-container.png" />
</div>
</div>

Compose runs each service in one or more **containers**.

**Notes:**

- A service either builds its image from a Dockerfile (`build`) or uses an
  existing one (`image`).
- The other keys are mostly options of `docker run` that you know: `environment`
  is `-e`, `ports` is `-p` and `volumes` is `-v`.
- `restart: always` tells Docker to start the container again when its process
  stops, as systemd does for the services of your server.
- `depends_on` starts the database before the application. It only waits for the
  database's **container to be started, not for PostgreSQL to be ready**: the
  first connections of the application may be refused. An appendix explains how
  to [wait for the database]({% link chapters/705-docker-compose/subject.md
  %}#appendix-wait-for-the-database).
- All the containers of a service are created from the same description. Running
  several of them is a way to scale that service.

---

### Services find each other by name

```yml
services:
  app:
    environment:
      DATABASE_URL: postgresql://app:${DB_PASSWORD}@db:5432/app
    ports:
      - '8080:3000'
  db:
    image: postgres:18
```

Compose creates **one network** for the application.

**Notes:**

All the services join that network, without anything to write in the Compose
file. On a network you create, Docker lets containers [reach each other by
name]({% link chapters/703-docker-isolation/subject.md
%}#reach-a-container-by-its-name), and Compose does the same with the name of
each service. In the URL of the database, `db` is a host name: the name of the
service.

Only `app` publishes a port, for your browser. The application reaches port 5432
of the database through their network, so the database does not need to publish
it, and nothing outside of Docker can connect to it.

---

## Describe the result, not the steps

```bash
$> docker compose up
```

Compose compares the **Compose file** with **what is running**, and makes the
changes needed to match it.

**Notes:**

The `docker run` commands are steps to follow. A Compose file is a description
of the result you want, and Compose works out the steps:

- The first time, it creates the network, the volume and the containers.
- If you then change the port of `app` in the file and run the same command
  again, it replaces the container of `app`, and leaves the one of `db` running.

---

## Containers are ephemeral

A container can be **removed and replaced** at any time.

<img class="w-7/10" src="./images/ephemeral-resource.jpg" />

**Notes:**

Compose replaces a container whenever its description changes, so nothing you
want to keep should be only in a container:

- **Code** goes in the image. Do not change it in a running container: build the
  image again and run a new container.
- **Configuration** is given to the container, with environment variables or
  mounted files. Do not put it in the image, especially passwords.
- **Data** goes in a volume, not in the container's writable layer, which is
  deleted with the container.

---

## Why use Docker Compose?

- **One command** to run a whole application
- **Shared** with the code, in the same repository
- **Portable**: the same file on your computer and on a server

**Notes:**

- Anyone who clones the repository can start the application and everything it
  needs, without installing a database.
- The Compose file documents how the application runs, and Git keeps the history
  of its changes.
- What differs between two machines, such as a password, is in environment
  variables, not in the file.

[yaml]: https://yaml.org
