# Tutor notes: 703 Docker Isolation

## Scope

The chapter has no slides. The subject page is a series of demonstrations done
on the student's computer, all with one image built at the start from the
official `nginx` image, with netcat and two editors added.

The networks part lists the three networks of a fresh installation (`bridge`,
the default; `host`, without network isolation; `none`, without networking),
then connects two containers with netcat on the default bridge network, by an IP
address read with `docker inspect`, as 407 did between computers. It creates two
networks of its own, shows that containers on different networks cannot connect,
relates their addresses to subnets in CIDR notation (see 406), and says that the
subnets are not the reason: Docker blocks the traffic between its networks. It
then reaches a container by its name, through the DNS server Docker runs on the
networks the student creates, and shows that this does not work on the default
bridge network. Creating networks by hand gives way to Compose, later.

The storage part shows, with nginx serving its welcome page on a published port,
that a change made in a container survives a stop and a start but not a removal,
and that two containers from one image do not share their changes. It says what
belongs in an image (code, dependencies, system packages) and what does not
(application data, uploaded files, configuration that changes). It then keeps
data outside the container, first with a bind mount of a directory of the
student's computer, edited from both sides, then with a named volume, which
Docker manages: an empty volume is filled with the image's files, its data is in
Docker Desktop's virtual machine on macOS and Windows, and Docker refuses to
remove it while a container uses it. A table compares the two, and the page
points back to the `guessit-db` container of 205, which a volume would have
made replaceable.

Optional: the "more" notes and callouts (netcat's `-w` option, nginx's simpler
configuration in the image, `df` showing the bind mount, mounting a volume for
PostgreSQL), and the appendix, "Dev containers are not a sandbox", which no
exercise uses.

## Left out

Taught later:

- Networks and volumes declared in a Compose file, where every service of an
  application joins one network and reaches the others by name: "Docker Compose"
  and "Deploy a web application with Docker Compose".

Not in the course: using the `host` and `none` networks, the other network
drivers, how Docker blocks traffic between networks or forwards a published port
(firewall rules are never shown), `docker network connect`, IPv6, `tmpfs`
mounts, volume drivers, backing up a volume, the owner and permissions of files
in a bind mount, and writing a dev container's configuration.

## Key concepts and vocabulary

- **Docker network**: a network Docker creates for containers. Each container
  on it has its own IP address there.
- **Default bridge network** (`bridge`): the network of containers started
  without `--network`. Its containers reach each other by IP address only.
- **User-defined network**: one created with `docker network create`. Docker
  runs a **DNS server** on it, so a container's name is also its address.
- **Isolated networks**: Docker blocks the traffic between two of its networks,
  whatever their subnets.
- **Publish a port**: `-p <host-port>:<container-port>`, the only way for
  something outside Docker to connect to a container.
- **Writable layer**: kept when a container is stopped, deleted when it is
  removed.
- **Bind mount**: a directory of the host mounted in the container,
  `-v <host-path>:<container-path>`. Both see the same files; it is not a copy.
- **Volume**: storage managed by Docker, mounted by name,
  `-v <volume-name>:<container-path>`. It exists apart from any container.
- **Mount point** (`Mountpoint`): where Docker keeps a volume's data on the
  host, or in Docker Desktop's virtual machine.
- **Dev container**: a container to develop in, opened by an editor.

## Misconceptions

- **Misconception:** stopping a container loses the changes made in it.
  **Correction:** stopping keeps its writable layer; removing it deletes the
  layer.
  Question that reveals it: "You changed the welcome page, then ran `docker stop
web` and `docker start web`. Which page do you see?"
- **Misconception:** containers on two networks cannot connect because their
  subnets differ.
  **Correction:** routers connect subnets, and the containers reach the
  Internet. Docker blocks the traffic between its own networks.
- **Misconception:** a container can be reached by its name anywhere.
  **Correction:** only from containers on the same network that the student
  created. Not on the default bridge network, and not from the browser.
- **Misconception:** a port must be published for two containers to talk.
  **Correction:** containers on the same network connect to each other's ports
  directly. Publishing is for what is outside Docker.
- **Misconception:** `127.0.0.1` in a container is the student's computer.
  **Correction:** the container has its own network, with its own loopback
  address.
- **Misconception:** a bind mount copies the directory into the container.
  **Correction:** it is the same directory, seen from both sides; a change on
  either side is seen at once on the other.
- **Misconception:** a new volume is empty in the container.
  **Correction:** an empty volume is first filled with the files the image has
  at that path. A bind mount is not, which is why an empty directory gives
  nginx's `403 Forbidden`.
- **Misconception:** `docker commit` is the way to keep a container's data.
  **Correction:** it bakes data into an image. Data the application writes
  belongs in a volume or a bind mount.
- **Misconception:** a volume on macOS or Windows is a folder of the computer.
  **Correction:** it is in Docker Desktop's virtual machine; Docker Desktop's
  Volumes section shows its files.
- **Misconception:** a dev container protects the computer from the code run in
  it.
  **Correction:** the editor opens the project as a bind mount, shares Git
  credentials and the SSH agent, and talks to the computer. Optional appendix.

## Used in

The rest of the Docker section relies on networks, published ports and volumes
as shown here. In particular:

- "Explore container isolation" practises two containers on one port, two file
  systems with a shared volume, and names on a created network.
- "Docker Compose" describes networks and volumes in a Compose file.
- "Deploy a web application with Docker Compose" has its services reach each
  other by name on the network Compose creates, publishes only the application's
  port, mounts the SQL file that creates the table as a bind mount, and keeps the
  database in a named volume. An optional part separates the networks.
