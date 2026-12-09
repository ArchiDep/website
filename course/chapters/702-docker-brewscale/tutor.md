# Tutor notes: 702 Containerize a web application using Docker

## Starting point

- 701 Docker: images and containers, `docker run`, `-d`, `--rm`, `--name`,
  `docker ps`, `docker exec`, and a Dockerfile with `FROM`, `RUN` and `COPY`,
  built with `docker build -t`.
- 512 Horizontally scale a web application with nginx as a load balancer:
  Brewscale deployed on the server, built with `mvn package`, run by the
  `brewscale` system user from a systemd unit template, with
  `BREWSCALE_HOST=127.0.0.1` in the unit file. Docker Desktop installed to run
  Locust, with the WSL integration on Windows, and a `brewscale` clone on the
  student's computer. The three baristas should still be running.
- 515 Deploy a multi-component web application with nginx: its last step moves
  the backend off port 3001, which this exercise uses on the server.
- 404 Run your own virtual server on Microsoft Azure: ports 3000 and 3001 open
  in the server's firewall rules.
- 411 How a computer works: instruction sets, which explain why the image is
  built again on the server.
- 204 Hello GitHub: forking a repository.

The first part is done on the student's computer (in the WSL on Windows), the
second on the server over SSH, where every `docker` command needs `sudo`. The
page's examples use the user `jde` and the hostname `jde.archidepN.ch`.

## Learning objectives

Writing a Dockerfile that does what the student did by hand in 512 (base image
with Java and Maven, a system user, a working directory, the code, the build,
the switch of user and the command), building it and running it, publishing a
port to reach it, then building and running the same Dockerfile on the server
and finding the container among the server's processes. The page's "What have I
done?" states what the student should understand afterwards.

The student writes the Dockerfile from the page's explanations and the
Brewscale README. Its full solution, with the `.dockerignore` file, is in the
page's solution box under "Map your container's ports", left out until the
class has covered the chapter. Not in it: the multi-stage build (an appendix of
701), publishing the image to a registry, `EXPOSE` beyond the optional callout
that describes it, `ENTRYPOINT`, environment variables in the Dockerfile, Alpine
images, and replacing the systemd deployment: the container on the server is a
demonstration, stopped at the end.

## Where it leads

The rest of the Docker section relies on writing, building and running an
image as done here. In particular:

- "Docker Isolation" explains the default bridge network the container ran on,
  and the publishing of ports.
- "Deploy a PHP application with Docker Compose" writes a Dockerfile for the
  application it deploys, publishes a port, and runs it on the server with the
  Docker installed here.
- "Deploy web applications with a database to Render" has a platform build an
  image from a Dockerfile.

## Key steps

- **"Requirements"**. Expected: the fork cloned into `brewscale-docker`, beside
  the `brewscale` clone from 512, which stays as it is.
- **"Create a `.dockerignore` file"**.
  Question after: "Why ignore `target`, when Docker will build the application
  anyway?" (The image builds its own; a copy from the computer is not needed.)
- **"Choose a base image"**. The page asks for an official Maven image whose tag
  names Maven 3.9 and `eclipse-temurin` 25, not ending in `alpine`.
  Question before: "On your server, you installed Java and Maven with `apt`.
  Which instruction of the Dockerfile replaces that?" (`FROM`.)
- **"Create a user"**.
  Question after: "Why is there no `sudo` in this command?" (The instructions of
  a Dockerfile run as `root`.)
- **"Copy files to the working directory"**.
  Question after: "Which of your files does `COPY ./ ./` leave out?" (Those in
  `.dockerignore`.)
- **"Build the application"** and **"Switch user"**.
  Question before: "Why must the build come before `USER`?" (The `brewscale`
  user cannot write in the directory, which belongs to `root`.)
- **"Launch the application"**.
  Question after: "What is the difference between `RUN mvn package` and `CMD`?"
  (The first runs during the build; the second when a container starts.)
- **"Build and run the image"**.
  Expected: `brewscale:latest` in `docker images`; `docker run brewscale` prints
  two lines about `/root` that the page says to ignore, then `The barista
listening on 0.0.0.0:3000, brewing in 1s`. The browser cannot connect to
  `http://localhost:3000`, and the page asks the student to think why.
  Question after: "Brewscale listens on port 3000. Port 3000 of which network?"
  (The container's own.)
- **"Map your container's ports"**.
  Question before: "In `-p 8080:3000`, which port is on your computer?" (8080.)
  Expected after: the café in plain brown at `http://localhost:8080`.
- **"Compare with your server"**: a table mapping each instruction to what the
  student did by hand in 512.
- **"Install Docker on the server"**: Docker's official instructions for Ubuntu.
- **"Build the Docker image on the server"**.
  Question before: "Why build the image again instead of copying the one from
  your computer?" (It may be for another instruction set; a "more" note says
  so.)
  Question after: "Why `sudo` on the server and not on your computer?" (The
  daemon runs as `root`; Docker Desktop gives the student's user access.)
- **"Run the containerized Brewscale application on the server"**.
  Expected: the café in plain brown at `http://jde.archidepN.ch:3001`, while
  `https://brewscale.jde.archidepN.ch` keeps its coloured baristas.
- **"Find the container among your processes"**.
  Question before: "Will `ps -ef` on the server list the barista in the
  container?" (Yes, it is a process of the server.)
  Expected: a `java -jar target/brewscale.jar` process without a number, owned
  by `999` or another name; inside the container, the same barista as PID 1;
  the same kernel version from `uname -r` on both.
  Question after: "Why is the barista PID 1 in the container, and another number
  outside?" (The container has its own view of the processes.)
- **"Stop the container"**. Expected: `sudo docker ps` lists nothing.

## Common pitfalls

- **`useradd: not found` during the build**: the base image is an Alpine one,
  which the page says not to choose. Hint: what does the tag of your `FROM` end
  with?
- **`mvn: not found` during the build**: the base image has Java but not Maven,
  such as `eclipse-temurin:25`. Hint: which image of the Docker Hub comes with
  both?
- **`mvn package` fails with `Could not create local repository at
/home/brewscale/.m2/repository`**: `USER` comes before `RUN mvn package`, so
  the build runs as `brewscale`, a system user without a home directory, which
  cannot write in `/brewscale` either. Hint: which user runs each instruction of
  your Dockerfile, and which of them needs to write files?
- **`docker build` never ends, with the barista's start-up message in its
  output**: the Dockerfile starts Brewscale with `RUN` instead of `CMD`, so the
  build waits for a server that never stops. Hint: which instruction runs during
  the build, and which when a container starts?
- **The café is reachable on neither port, or Docker publishes the wrong one**:
  the two ports of `-p` are swapped. Hint: which side of the colon is your
  computer?
- **`docker: command not found` in the WSL, or `Cannot connect to the Docker
daemon`**: Docker Desktop is not running, or not integrated with the WSL. The
  troubleshooting of 512 covers both.
- **`permission denied while trying to connect to the Docker daemon socket` on
  the server**: the command was run without `sudo`. Hint: which user does the
  daemon accept requests from?
