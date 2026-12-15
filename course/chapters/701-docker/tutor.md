# Tutor notes: 701 Docker

## Scope

The slides and the subject page hold different parts, with little overlap.

The slides hold why containers exist and what they are. Portability is the
problem: hardware architectures, operating system variations and dependencies.
Virtual machines solve it with a hypervisor and a full operating system each;
containers solve it with only the application and its dependencies, on the
host's kernel, with process-level isolation. The slides give the two limits of
portability: most images hold Linux programs, which need a Linux kernel, so
Docker Desktop runs one in a virtual machine on macOS and Windows; and an image
is built for one family of processors, such as `linux/amd64` or `linux/arm64`,
because a compiled program only runs on processors with its instruction set (see
411). A slide says that a container is an isolated process: it shares the
processor, the memory and the kernel with the other processes, and has its own
view of the files, the network and the processes, where its first process has
the process ID 1. The slides then define an image (an inert package, like a
program) and a container (a running instance of an image, like a process), and
the three parts of the workflow: the client (the `docker` command or Docker
Desktop), the daemon `dockerd`, which does the work, and a registry such as
Docker Hub.

The subject page is a hands-on primer, done on the student's computer. It runs
`hello-world` and `ubuntu` containers, lists images and containers, removes
them, and compares a few commands run on the machine and in a container to show
the isolation of processes and files, and with `uname` that a container has no
kernel of its own. It builds a "fortune clock" by hand in an interactive
container, saves it with `docker commit` as two tagged images, then runs
containers in the background, reads their logs, stops, restarts and removes
them. It then explains image layers, identified by hashes like Git's objects,
the writable layer each container adds on top, copy-on-write, and what layers
mean for the size of images on disk. The Dockerfile part rebuilds the clock with
`FROM`, `RUN` and `COPY`: the build context sent to the daemon, one layer per
instruction, and the build cache, which stops at the first instruction whose
input changed. It ends with `docker exec` and with containers meant to be
ephemeral, linked to the Processes factor of the twelve-factor app.

Optional: the "more" notes and callouts, including the one on why the `ubuntu`
image is not a whole operating system (no bootloader, kernel or init system, so
no systemd), the long "Total image size" walkthrough of the numbers, and the
appendix on multi-stage builds, which no exercise uses.

## Left out

Taught later:

- `WORKDIR`, `USER`, `CMD`, `.dockerignore`, publishing a port with `-p`, and
  running the application as a user other than `root`: "Containerize a web
  application using Docker".
- Docker networks, reaching a container by name, bind mounts and volumes:
  "Docker Isolation".
- Running several containers as one application with a Compose file: "Docker
  Compose".
- Healthchecks, declared in a Compose file: an optional appendix of "Docker
  Compose". The Dockerfile's `HEALTHCHECK` is not in the course.
- A platform that builds an image from a Dockerfile: "Deploy web applications
  with a database to Render".

Not in the course: how the kernel isolates a container (namespaces and cgroups
are never named), the hypervisor beyond its one-line definition, publishing an
image to a registry (`docker push`, `docker login`), `ENTRYPOINT`, `ENV`, `ARG`,
`ADD`, building for another architecture, cleaning up with `docker
system prune`, Podman and other container engines, and Kubernetes.

## Key concepts and vocabulary

- **Portability**: running software on different environments with little or no
  change.
- **Virtual machine**: a whole computer simulated by a **hypervisor**, with its
  own operating system and kernel.
- **Container**: one or more isolated processes, run by the host's kernel, with
  their own view of the files, the network and the processes.
- **Host**: the machine Docker runs on. On macOS and Windows, the containers run
  in the Linux virtual machine of Docker Desktop.
- **Image**: the read-only files a container starts from, everything but the
  kernel. **An image is to a container what a program is to a process.**
- **Tag**: the version part of an image name, as in `fortune-clock:2.0`;
  `latest` when none is given.
- **Client**, **daemon** (`dockerd`) and **registry** (Docker Hub): the command
  the student types, the process that does the work, and where images are
  downloaded from.
- **Layer**: one set of differences from the layer before it, identified by a
  hash of its contents. An image is a stack of read-only layers.
- **Writable layer**: the thin layer each container adds on top of its image;
  it is deleted with the container.
- **Union file system** and **copy-on-write**: the container sees all layers as
  one file system; a file written is first copied into the writable layer.
- **Dockerfile**: the instructions to build an image. **Build context**: the
  directory sent to the daemon, from which `COPY` takes its files.
- **Build cache**: layers reused from an earlier build, until the first
  instruction whose instruction or files changed.
- **Ephemeral**: a container can be removed and replaced by a new one from the
  same image, with no manual setup.

## Misconceptions

- **Misconception:** a container is a small virtual machine, with its own
  operating system and kernel, which boots.
  **Correction:** a container does not boot. Its processes run on the kernel of
  the host, which is already running, and are processes of the host like any
  other, with their own view of the machine. On macOS and Windows, that kernel is
  the Linux of Docker Desktop's virtual machine, not the computer's own.
  Question that reveals it: "What will `uname -a` print in a container on a
  Linux server?"
- **Misconception:** the `ubuntu` image is a whole Ubuntu, like the student's
  server.
  **Correction:** it holds only some of the programs and libraries, and `apt`.
  It has no kernel and no systemd, and not even an editor.
- **Misconception:** an image runs on any machine with Docker.
  **Correction:** it needs a Linux kernel (provided by a virtual machine on
  macOS and Windows), and it is built for one instruction set.
- **Misconception:** changes made in a container are saved in its image.
  **Correction:** they go in the container's writable layer. The image does not
  change, unless the container is committed to a new image.
- **Misconception:** a container keeps running once started, like a server.
  **Correction:** it runs as long as the process of its command. `echo` stops at
  once, a shell or the clock script keep it running.
- **Misconception:** `docker start` resumes a stopped container where it was.
  **Correction:** it runs the container's command again from the start, with the
  writable layer as it was left.
- **Misconception:** deleting a big file in a new layer makes the image smaller.
  **Correction:** the file is still in the earlier layer, as a file deleted in a
  Git commit is still in the history.
- **Misconception:** the sizes listed by `docker images` add up to the space
  used.
  **Correction:** layers shared by several images are stored once.
- **Misconception:** the `docker` command builds and runs containers itself.
  **Correction:** it sends requests to the daemon, which does the work. This is
  why the whole build context is sent before the build starts.
- **Misconception:** any change invalidates the whole build cache, or only the
  instruction that changed.
  **Correction:** the instructions before the change come from the cache; the
  changed one and all those after it are run again.
  Question that reveals it: "You edit `clock.sh`. Which instructions of the
  Dockerfile run again?"

## Used in

Every remaining exercise of the course that deploys an application does so with
Docker, by images and containers as taught here. In particular:

- "Containerize a web application using Docker" writes a Dockerfile for
  Brewscale, builds it, runs it on the student's computer and on the server, and
  finds the container among the server's processes.
- "Docker Isolation" builds a demonstration image, and uses the writable layer
  to explain why data disappears with a container.
- "Explore container isolation" runs containers in the background and with
  `docker exec`.
- "Deploy a web application with Docker Compose" writes a Dockerfile for the
  application it deploys.
- "Deploy web applications with a database to Render" has the platform build
  the image from a Dockerfile.
