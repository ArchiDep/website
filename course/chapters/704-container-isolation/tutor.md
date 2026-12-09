# Tutor notes: 704 Explore container isolation

## Starting point

- 703 Docker Isolation: published ports, networks created with `docker network
create`, names resolved by Docker's DNS server, and named volumes. Its notes
  hold the vocabulary and the misconceptions this exercise practises against.
- 701 Docker: `docker run -d --name`, `docker exec`, `docker ps` and `docker rm
-f`.
- 412 Watch your processes: "Two shells, two memories", where a file was how
  two shells of the server shared a value. The second part contrasts with it.
- 511 Deploy a web application with nginx as a reverse proxy: only one process
  can listen on a port.

Done on the student's computer (in the WSL on Windows), with Docker Desktop
running. The three parts are independent; each starts and ends with no
container left.

## Learning objectives

Seeing where a container's isolation stops and how to open it: each container
has its own ports, while a published port belongs to the computer; each
container has its own files, and a volume is shared by containers and outlives
them; containers reach each other by name only on a network the student
created, and the browser never does. The page's "What have I done?" states what
the student should understand afterwards.

Every command is given; the exercise asks for predictions. Each answer is in a
"Check your answer" box shown on the page (`reveal: always`). Not in it: bind
mounts, writing a Dockerfile, and anything on the server.

## Where it leads

Its point is the closing of its "What have I done?": an application and its
database in two containers, with a network between them and a volume for the
data. In particular:

- "Deploy a PHP application with Docker Compose" runs an application, its
  database and nginx in three containers that reach each other by name, keeps
  the database's data outside its container, and publishes only nginx's port.

## Key steps

- **"Two containers, one port"**.
  Question before `docker ps`: "Both nginx listen on port 80. Will both
  containers run?" (Yes, each has its own ports.)
  Expected: both `Up`, with `80/tcp` and no published port.
  Question before publishing both on 3000: "What will happen?" (The second fails
  with `port is already allocated`.)
  Question after: "Why could both listen on port 80, but not both be published
  on 3000?" (Port 3000 is the computer's, and there is only one.)
- **"Two containers, two file systems"**.
  Question before `docker exec web2 cat /tmp/answer.txt`: "Your two shells on
  the server shared a file. Will these two containers?" (No.)
  Expected: `No such file or directory`, then `42` once both mount the
  `answers` volume.
  Question before the third container: "Is the answer lost with the two
  containers?" (No, the volume outlives them.)
- **"Call me by my name"**.
  Question after `Could not resolve host: web1`: "Both are on the same network.
  Why does the name not work?" (No DNS on the default bridge network.)
  Expected on the `cafe` network: nginx's welcome page, with `<h1>Welcome to
nginx!</h1>`.
  Question after: "Can your browser open `http://web1`?" (No, it is not on the
  network and does not use Docker's DNS.)

## Common pitfalls

- **`Conflict. The container name "/web1" is already in use`**: the containers
  of an earlier part, or of a failed run, were not removed. Hint: what does
  `docker ps -a` list?
- **The first container also fails to be published on port 3000**: another
  program of the computer already listens on 3000, such as Guess It or a `web`
  container left over from 703, and the prediction no longer tests what it was
  meant to. Hint: what does `docker ps` list, and what else did you start on
  port 3000?
- **`docker volume rm answers` says the volume is in use**: a container that
  mounts it still exists. Hint: which containers does `docker ps -a` list?
- **`docker network create cafe` says the network already exists**: the part was
  run before without its clean-up. Hint: what does `docker network ls` list?
- **`docker: command not found` in the WSL, or `Cannot connect to the Docker
daemon`**: Docker Desktop is not running, or not integrated with the WSL. The
  troubleshooting of 512 covers both.
