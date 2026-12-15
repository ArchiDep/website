# Tutor notes: 705 Docker Compose

## Scope

The slides hold the concepts, the subject page the commands and the optional
appendices. Neither repeats the other.

The slides start from "one container, one job": an application and its database
run in two containers, each from an image with only what its job needs. They
show what it takes to run a small blog this way with `docker` commands (a
network, a volume, a build and two long `docker run`), then the same blog as a
Compose file. They go through what describes a service (`build` or `image`,
`depends_on`, `environment`, `ports`, `restart`, `volumes`), mostly as options
of `docker run` the student knows from 701 to 703, and through `${DB_PASSWORD}`,
replaced from the environment or from a `.env` file that is not committed. Two
ideas follow: services reach each other by name on the network Compose creates,
and the file describes a result, which `docker compose up` compares with what is
running. They end with what that implies for a container that can be replaced at
any time: code in the image, configuration given to the container, data in a
volume.

The subject page lists the `docker compose` commands (`up`, `build`, `ps`,
`logs`, `stop`, `down`) and says in a paragraph each what networks and volumes
are in a Compose file.

Optional: both appendices. "Wait for the database" explains that a started
container is not a ready one, and adds a healthcheck with `pg_isready` and
`depends_on` with `condition: service_healthy`. "Going further" names Traefik,
configs, secrets, Docker Swarm and Kubernetes in a few sentences each, as out of
scope.

## Left out

Taught later, all in "Deploy a web application with Docker Compose":

- Writing a Compose file, with a bind mount and a named volume, and the `name` of
  a project.
- `docker compose exec` and `docker compose restart`.
- Default values in variables (`${NAME:-default}`), several containers of one
  service with `scale`, and several networks: in its optional part.

Not in the course: using the tools of "Going further", the Dockerfile's
`HEALTHCHECK`, the other restart policies, `env_file`, profiles, several Compose
files for one application, `docker compose watch`, and the older
`docker-compose` command. YAML is used without being taught.

## Key concepts and vocabulary

- **Compose file** (`compose.yml`): the description of an application's
  services, networks and volumes, committed with its code.
- **Service**: how to run one part of the application, its image and its
  configuration. Compose runs it in one or more containers, all created from the
  same description.
- **Describe the result, not the steps**: `docker compose up` compares the file
  with what is running and makes only the changes needed.
- **The application's network**: Compose creates one, which all the services
  join without anything written in the file. The name of a service is its host
  name there.
- **Published port**: needed only for what connects from outside Docker, such as
  the browser.
- **`.env` file**: next to the Compose file, read by Compose to replace
  variables such as `${DB_PASSWORD}`. Not committed.
- **Ephemeral**: a container can be removed and replaced at any time, so nothing
  worth keeping is only in it.
- **Named volume**: declared at the top level of the file and mounted by a
  service. It outlives the containers.
- **Started** and **ready**: a container is started as soon as its process runs,
  ready once that process can do its job. A **healthcheck** tells the two apart
  (optional appendix).

## Misconceptions

- **Misconception:** Docker Compose replaces Docker, or runs containers itself.
  **Correction:** it asks the same Docker daemon for the same containers,
  networks and volumes the student created by hand in 703. `docker ps` lists its
  containers too.
- **Misconception:** a service is a container.
  **Correction:** a service is a description, from which Compose creates one or
  more containers.
- **Misconception:** `localhost` in the application's configuration reaches the
  database.
  **Correction:** in a container, `localhost` is that container. The host is the
  name of the database's service.
  Question that reveals it: "In the blog's `DATABASE_URL`, what is `db`?"
- **Misconception:** the database must publish its port for the application to
  connect to it.
  **Correction:** they are on the same network, where every port can be reached.
  Publishing would only open the database to what is outside Docker.
  Question that reveals it: "Why does `app` have `ports`, and `db` not?"
- **Misconception:** `depends_on` waits until the database accepts connections.
  **Correction:** it waits for the container to be started. PostgreSQL needs a
  few more seconds the first time.
- **Misconception:** to apply a change made in the Compose file, everything must
  be stopped or removed first.
  **Correction:** `docker compose up` again is enough: it replaces only the
  containers whose description changed.
  Question that reveals it: "You change the port of `app` and run `docker compose
up` again. What happens to the container of `db`?"
- **Misconception:** `docker compose up` always runs the latest code.
  **Correction:** it reuses the image it has already built. A change in the code
  needs `--build`.
- **Misconception:** `stop` and `down` do the same.
  **Correction:** `stop` keeps the containers and what was written in them;
  `down` removes them, and their network.
- **Misconception:** `down` deletes the database's data, or never does.
  **Correction:** it deletes what was only in the containers and keeps named
  volumes, unless `--volumes` is added.
- **Misconception:** variables in `.env` are all given to the containers.
  **Correction:** Compose only uses them to replace `${…}` in its file. A
  container gets the variables listed in its service's `environment`.
- **Misconception:** `restart: always` restarts an unhealthy container.
  **Correction:** it acts when the container's process stops, not when a
  healthcheck fails (optional appendix).

## Used in

One exercise relies on this subject, and on all of it: "Deploy a web application
with Docker Compose" writes the Dockerfile and the Compose file of Guess It and
its PostgreSQL database, runs them on the student's computer, then on the
server. Its going further part uses several containers of one service, and
several networks. Its page links the appendix on waiting for the database, which
it does not require.
