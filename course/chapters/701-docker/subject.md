---
title: Docker
excerpt_separator: <!-- more -->
---

Learn how to containerize your web applications with Docker.

<!-- more -->

## A Docker primer

The following sections introduce the main Docker concepts by showing you how to
create and run containers based on images, commit changes to images, and manage
containers.

### Install Docker

You need to have Docker installed on your machine. To do so, install [Docker
Desktop][docker-desktop] and use the recommended settings.

### Make sure Docker is working

Run a `hello-world` container to make sure everything is installed correctly:

```bash
$> docker run hello-world

Unable to find image 'hello-world:latest' locally
latest: Pulling from library/hello-world
58dee6a49ef1: Pull complete
c3bdf82c34d1: Download complete
Digest: sha256:1e4c05b897a751332ce85c7e9449da2d93514ea2dea6dbb0e2753c9e949b2bfa
Status: Downloaded newer image for hello-world:latest

Hello from Docker!
This message shows that your installation appears to be working correctly.

To generate this message, Docker took the following steps:
 1. The Docker client contacted the Docker daemon.
 2. The Docker daemon pulled the "hello-world" image from the Docker Hub.
    (arm64v8)
 3. The Docker daemon created a new container from that image which runs the
    executable that produces the output you are currently reading.
 4. The Docker daemon streamed that output to the Docker client, which sent it
    to your terminal.

To try something more ambitious, you can run an Ubuntu container with:
 $ docker run -it ubuntu bash

Share images, automate workflows, and more with a free Docker ID:
 https://hub.docker.com/

For more examples and ideas, visit:
 https://docs.docker.com/get-started/
```

If your output is similar, it means Docker is working correctly on your machine.
Read the displayed message carefully, as it explains what just happened.

You can move on to the next section.

### Run a container from an image

There are many official and community images available on the [Docker
Hub][hub-explore]. For this tutorial, start by pulling the [official `ubuntu`
image][hub-ubuntu] from the hub:

```bash
$> docker pull ubuntu
Using default tag: latest
latest: Pulling from library/ubuntu
cb456b7bdd30: Pull complete
d9711e48cf8a: Pull complete
753a925e05f4: Download complete
Digest: sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd
Status: Downloaded newer image for ubuntu:latest
docker.io/library/ubuntu:latest
```

{% note type: more %}

The `ubuntu` image contains a headless [Ubuntu operating system][ubuntu] with
only minimal packages installed. The programs in these packages are compiled, so
they only run on processors that have [their instruction
set][hcw-instruction-sets]. This is why the image is published for several
families of processors, such as `linux/amd64` and `linux/arm64`. Docker pulls the
one that matches yours.

{% endnote %}

{% callout type: more, id: docker-container-os %}

Wait. I thought Docker containers did not contain an OS? In a typical Linux
distribution, you usually get:

- A **bootloader**, which loads a kernel
- The **kernel**, which manages the system and loads an init system
- An **init system**, which sets up and runs everything else
- **Everything else** (binaries, shared libraries, etc)

This is the chain of programs you saw when you learned [how a computer
boots][hcw-booting]. A **container does not boot**. It has no bootloader, no
kernel and no init system of its own: its processes run on the **kernel of the
machine Docker runs on**, which is already running. The image only provides some
of the "everything else".

The `ubuntu` Docker image contains the minimal set of Ubuntu binaries and shared
libraries, as well as the `apt` package manager. For instance, `systemd` is not
included.

{% endcallout %}

You can list available images with `docker images`:

```bash
$> docker images
IMAGE                ID             DISK USAGE   CONTENT SIZE
hello-world:latest   1e4c05b897a7       22.6kB         10.3kB
ubuntu:latest        a8417def3fc3        181MB         44.9MB
```

Run a **container** based on that image with `docker run <image> [command...]`.
The following command runs an Ubuntu container:

```bash
$> docker run ubuntu echo "hello from ubuntu"
hello from ubuntu
```

Running a container means **executing the specified command**, in this case
`echo "hello from ubuntu"`, **in an isolated container started from an image**,
in this case the Ubuntu image. The `echo` binary that is executed is the one
provided by the Ubuntu OS in the image, not your machine.

If you list running containers with `docker ps`, you will see that the container
we just ran is **not running**. A container **stops as soon as the process
started by its command is done**. Since `echo` is not a long-running command,
the container stopped right away:

```bash
$> docker ps
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
```

You can see the stopped container with `docker ps -a`, which lists all
containers regardless of their status:

```bash
$> docker ps -a
CONTAINER ID   IMAGE         COMMAND                  CREATED              STATUS                          PORTS     NAMES
cbcf66e72043   ubuntu        "echo 'hello from ub…"   23 seconds ago       Exited (0) 22 seconds ago                 compassionate_tu
5827fb3b9354   hello-world   "/hello"                 About a minute ago   Exited (0) About a minute ago             tender_diffie
```

You can remove a stopped container or containers with `docker rm`, using either
its ID or its name:

```bash
$> docker rm compassionate_tu 5827fb3b9354
compassionate_tu
5827fb3b9354

$> docker ps -a
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
```

You can also add the `--rm` option to `docker run` to run a container and
automatically remove it when it stops:

```bash
$> docker run --rm ubuntu echo "hello from ubuntu"
hello from ubuntu
```

No new container should appear in the list:

```bash
$> docker ps -a
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
```

### Container isolation

A container is not a small computer: it is one or more **processes**, run by the
same processor and managed by the same kernel as every other process of the
machine. Like any processes, they are [isolated][hcw-os]: no other process can
read or write their memory.

Docker asks the kernel to isolate them further, by giving them their own view of
the machine. When you start a container with `docker run`, you get more
[security][docker-security] features:

- **Process isolation:** processes running within a container cannot see, and even less
  affect, processes running in another container, or in the host system.

  See the difference between running `ps -e` and `docker run --rm ubuntu ps -e`,
  which will show you all running processes on your machine, and the same as
  seen from within a container, respectively.

- **File system isolation:** a container has its own file system separate from
  your machine's. See the difference between running the following commands:
  - `ls -la /` and `docker run --rm ubuntu ls -la /`, which will show you all
    files at the root of your file system, and all files at the root of the
    container's file system, respectively.
  - `bash --version` and `docker run --rm ubuntu bash --version`, which will
    show you that the Bash shell on your machine is (probably) not the exact
    same version as the one in the image.

- **Network isolation:** a container doesn't get privileged access to the
  sockets or interfaces of another container. Of course, containers can interact
  with each other through their respective network interface, just like they can
  interact with external hosts. We will see examples of this later.

What a container does **not** have is a kernel of its own. The `uname` command
shows which kernel you are running on. Compare `uname -a` and `docker run --rm
ubuntu uname -a`:

- **On a Linux server**, both show the same kernel: the server's.
- **On macOS or Windows**, the container shows a Linux kernel which is not that
  of your operating system. Linux programs need a Linux kernel, so Docker Desktop
  runs one in a virtual machine, and runs all of your containers on it.

### Run multiple commands in a container

You can run commands more complicated than `echo`. For example, let's run a
[Bash shell][bash].

Since this is an interactive command, add the `-i` (interactive) and `-t`
(pseudo-TTY) options to `docker run`:

```bash
$> docker run -it ubuntu bash
root@e07f81d7941d:/#
```

This time you are running a Bash shell, which is a **long running command**. The
process running the shell will not stop until you manually type `exit` in the
shell, so the **container is not stopping** either.

You should have a new command line prompt (`root@e07f81d7941d:/#` in this
example), indicating that you are within the container:

```bash
root@e07f81d7941d:/#
```

You can now run any command you want within the running container:

```bash
root@e07f81d7941d:/# date
Mon Dec  7 08:41:32 UTC 2026
```

You can make changes to the container. Since this is an Ubuntu container, you
can install packages. Update the package lists first with `apt update`:

```bash
root@e07f81d7941d:/# apt update
Get:1 http://security.ubuntu.com/ubuntu resolute-security InRelease [137 kB]
...
Fetched 28.2 MB in 3s (9535 kB/s)
11 packages can be upgraded. Run 'apt list --upgradable' to see them.
```

Install the `fortune` package:

```bash
root@e07f81d7941d:/# apt install -y fortune
Installing:
  fortune-mod

Installing dependencies:
  fortunes-min  librecode3

Suggested packages:
  fortunes  x11-utils  bsdextrautils

Summary:
  Upgrading: 0, Installing: 3, Removing: 0, Not Upgrading: 11
  Download size: 363 kB
  Space needed: 1863 kB / 3929 MB available

Get:1 http://archive.ubuntu.com/ubuntu resolute/main arm64 librecode3 arm64 3.7.15-3 [277 kB]
...
Fetched 363 kB in 1s (307 kB/s)
...
```

The [`fortune`][fortune] command prints a quotation/joke such as the ones found in fortune cookies
(hence the name):

```bash
root@e07f81d7941d:/# /usr/games/fortune
Your motives for doing whatever good deed you may have in mind will be
misinterpreted by somebody.
```

Let's create a **fortune clock script** that tells the time and a fortune every
5 seconds.

The `ubuntu` container image is very minimal, as most images are, and doesn't
provide any editor such as `nano` or `vim`. Install one now:

```bash
root@e07f81d7941d:/# apt install nano  # or vim
```

Open a new file `/usr/local/bin/clock.sh` with your favorite editor:

```bash
root@e07f81d7941d:/# nano /usr/local/bin/clock.sh
```

Paste the following script into the file:

```bash
#!/bin/bash
trap "exit" SIGTERM SIGHUP SIGINT EXIT
while true; do
  echo It is $(date)
  /usr/games/fortune
  echo
  sleep 5
done
```

Make the script executable:

```bash
root@e07f81d7941d:/# chmod +x /usr/local/bin/clock.sh
```

Make sure it works. Since the `/usr/local/bin` directory is in the PATH by
default on Linux, you can simply execute `clock.sh` without using its absolute
path:

```bash
root@e07f81d7941d:/# clock.sh
It is Mon Dec 7 08:47:37 UTC 2026
You have no real enemies.

It is Mon Dec 7 08:47:42 UTC 2026
Beware of a dark-haired man with a loud tie.

It is Mon Dec 7 08:47:47 UTC 2026
If you sow your wild oats, hope for a crop failure.
```

Use Ctrl-C to stop the clock script. Then use `exit` to stop the Bash shell:

```bash
root@e07f81d7941d:/# exit
```

Since the Bash process has exited, the container has stopped as well:

```bash
$> docker ps -a
CONTAINER ID   IMAGE     COMMAND   CREATED         STATUS                      PORTS     NAMES
e07f81d7941d   ubuntu    "bash"    6 minutes ago   Exited (130) 1 second ago             sweet_euclid
```

### Commit a container's state to an image manually

Retrieve the name or ID of the previous container, in this example `sweet_euclid`.
You can **create a new image based on that container's state** with the `docker
commit <container> <repository:tag>` command:

```bash
$> docker commit sweet_euclid fortune-clock:1.0
sha256:a75b53428e21886edb6ff9224fe75390a90686555eab55f493c541e49a328b84
```

You can see the new image in the list of images:

```bash
$> docker images
IMAGE                ID             DISK USAGE   CONTENT SIZE
fortune-clock:1.0    a75b53428e21        260MB         74.6MB
hello-world:latest   1e4c05b897a7       22.6kB         10.3kB
ubuntu:latest        a8417def3fc3        181MB         44.9MB
```

That image contains the `/usr/local/bin/clock.sh` script we created, so we can run it directly with
`docker run <image> [command...]`:

```bash
$> docker run --rm fortune-clock:1.0 clock.sh
It is Mon Dec 7 08:55:54 UTC 2026
You will have good luck and overcome many hardships.

It is Mon Dec 7 08:55:59 UTC 2026
While you recently had your problems on the run, they've regrouped and
are making another attack.
```

Again, our `clock.sh` script is a long-running command (due to the `while`
loop). The container will keep running until the script is stopped. Use Ctrl-C
to stop it (the container will stop and be removed automatically thanks to the
`--rm` option).

That's nice, but let's create a fancier version of our clock. Run a new Bash
shell based on our `fortune-clock:1.0` image:

```bash
$> docker run -it fortune-clock:1.0 bash
root@4b38e523336c:/#
```

This new container is **based off of our `fortune-clock:1.0` image**, so it
already contains what we've done so far, i.e. the `fortune` command is
already installed and the `clock.sh` script is where we put it:

```bash
root@4b38e523336c:/# /usr/games/fortune
You are working under a slight handicap.  You happen to be human.

root@4b38e523336c:/# cat /usr/local/bin/clock.sh
#!/bin/bash
trap "exit" SIGTERM SIGHUP SIGINT EXIT
while true; do
  echo It is $(date)
  /usr/games/fortune
  echo
  sleep 5
done
```

Install the `cowsay` package:

```bash
root@4b38e523336c:/# apt-get install -y cowsay
Reading package lists... Done
Building dependency tree... Done
Reading state information... Done
The following additional packages will be installed:
  libgdbm-compat4t64 libgdbm6t64 libperl5.40 libtext-charwidth-perl netbase perl perl-base perl-modules-5.40
Suggested packages:
  filters cowsay-off gdbm-l10n perl-doc libterm-readline-gnu-perl | libterm-readline-perl-perl make libtap-harness-archive-perl
The following NEW packages will be installed:
  cowsay libgdbm-compat4t64 libgdbm6t64 libperl5.40 libtext-charwidth-perl netbase perl perl-modules-5.40
The following packages will be upgraded:
  perl-base
1 upgraded, 8 newly installed, 0 to remove and 10 not upgraded.
Need to get 10.1 MB of archives.
After this operation, 53.5 MB of additional disk space will be used.
Get:1 http://archive.ubuntu.com/ubuntu resolute-updates/main arm64 perl-base arm64 5.40.1-7ubuntu0.5 [1784 kB]
...
Fetched 10.1 MB in 1s (6956 kB/s)
...
```

Edit the clock script with your favorite editor:

```bash
root@4b38e523336c:/# nano /usr/local/bin/clock.sh  # or vim
```

Modify the line calling `fortune` to pipe into the `cowsay` command:

```bash
/usr/games/fortune | /usr/games/cowsay
```

The final script should look like this:

```bash
#!/bin/bash
trap "exit" SIGTERM SIGHUP SIGINT EXIT
while true; do
  echo It is $(date)
  /usr/games/fortune | /usr/games/cowsay
  echo
  sleep 5
done
```

Test your improved clock script:

```bash
root@4b38e523336c:/# clock.sh
It is Mon Dec 7 09:02:21 UTC 2026
 ____________________________________
/ Look afar and see the end from the \
\ beginning.                         /
 ------------------------------------
        \   ^__^
         \  (oo)\_______
            (__)\       )\/\
                ||----w |
                ||     ||

It is Mon Dec 7 09:02:26 UTC 2026
 _______________________________________
/ One of the most striking differences  \
| between a cat and a lie is that a cat |
| has only nine lives.                  |
|                                       |
| -- Mark Twain, "Pudd'nhead Wilson's   |
\ Calendar"                             /
 ---------------------------------------
        \   ^__^
         \  (oo)\_______
            (__)\       )\/\
                ||----w |
                ||     ||
```

Much better. Exit Bash to stop the container:

```bash
root@4b38e523336c:/# exit
```

You should now have two stopped containers. The one in which we created the
original clock script, and the newest one we just stopped:

```bash
$> docker ps -a
CONTAINER ID   IMAGE               COMMAND   CREATED          STATUS                                PORTS     NAMES
4b38e523336c   fortune-clock:1.0   "bash"    3 minutes ago    Exited (130) Less than a second ago             peaceful_turing
e07f81d7941d   ubuntu              "bash"    12 minutes ago   Exited (130) 6 minutes ago                      sweet_euclid
```

Let's create an image from that latest container, in this case `peaceful_turing`:

```bash
$> docker commit peaceful_turing fortune-clock:2.0
sha256:2a68c54153c20c02f6c8d093f0f5e0e64a50aecc6c3ad783bcdcde9969637662
```

As before, the image is available in the list of images:

```bash
$> docker images
IMAGE                ID             DISK USAGE   CONTENT SIZE
fortune-clock:1.0    a75b53428e21        260MB         74.6MB
fortune-clock:2.0    2a68c54153c2        344MB         89.5MB
hello-world:latest   1e4c05b897a7       22.6kB         10.3kB
ubuntu:latest        a8417def3fc3        181MB         44.9MB
```

You can run it:

```bash
$> docker run --rm fortune-clock:2.0 clock.sh
It is Mon Dec 7 09:06:21 UTC 2026
 ________________________________________
/ Living your life is a task so          \
| difficult, it has never been attempted |
\ before.                                /
 ----------------------------------------
        \   ^__^
         \  (oo)\_______
            (__)\       )\/\
                ||----w |
                ||     ||
```

Use Ctrl-C to stop the script (and the container).

Your **previous image is still available** under the `1.0` tag. You can run it
again:

```bash
$> docker run --rm fortune-clock:1.0 clock.sh
It is Mon Dec 7 09:08:04 UTC 2026
You attempt things that you do not even plan because of your extreme stupidity.
```

Use Ctrl-C to stop the script (and the container).

### Run containers in the background

Until now we've only run a container command **in the foreground**, meaning that
Docker takes control of our console and forwards the script's output to it.

You can run a container command **in the background** by adding the `-d` or
`--detach` option. Let's also use the `--name` option to give it a specific name
instead of using the default randomly generated one:

```bash
$> docker run -d --name clock fortune-clock:2.0 clock.sh
06eb72c218051c77148a95268a2be45a57379c330ac75a7260c16f89040279e6
```

This time, the `docker run` command simply prints the ID of the container it has
launched, and exits immediately. But you can see that the container is indeed
running with `docker ps`, and that it has the correct name:

```bash
$> docker ps
CONTAINER ID   IMAGE               COMMAND      CREATED         STATUS         PORTS     NAMES
06eb72c21805   fortune-clock:2.0   "clock.sh"   6 seconds ago   Up 6 seconds             clock
```

### Access container logs

You can use the `docker logs <container>` command to see the **output of a
container running in the background**:

```bash
$> docker logs clock
It is Mon Dec 7 09:12:06 UTC 2026
 _____________________________________
< Excellent day to have a rotten day. >
 -------------------------------------
        \   ^__^
         \  (oo)\_______
            (__)\       )\/\
                ||----w |
                ||     ||
...
```

Add the `-f` option to keep following the log **output in real time**:

```bash
$> docker logs -f clock
It is Mon Dec 7 09:13:36 UTC 2026
 _________________________________________
/ I have never let my schooling interfere \
| with my education.                      |
|                                         |
\ -- Mark Twain                           /
 -----------------------------------------
        \   ^__^
         \  (oo)\_______
            (__)\       )\/\
                ||----w |
                ||     ||
```

Use Ctrl-C to stop. Note that the container still keeps running in the
background. You simply stopped following the logs.

### Stop and restart containers

You may **stop a container running in the background** with the `docker stop`
command:

```bash
$> docker stop clock
clock
```

You can check that it has indeed stopped:

```bash
$> docker ps -a
CONTAINER ID   IMAGE               COMMAND      CREATED              STATUS                        PORTS     NAMES
06eb72c21805   fortune-clock:2.0   "clock.sh"   About a minute ago   Exited (0) 3 seconds ago                clock
4b38e523336c   fortune-clock:1.0   "bash"       7 minutes ago        Exited (130) 3 minutes ago              peaceful_turing
e07f81d7941d   ubuntu              "bash"       16 minutes ago       Exited (130) 10 minutes ago             sweet_euclid
```

You can **restart** it with the `docker start <container>` command. This will
**re-execute the command** that was originally given to `docker run <container>
[command...]`, in this case `clock.sh`:

```bash
$> docker start clock
clock
```

It's running again:

```bash
$> docker ps
CONTAINER ID   IMAGE               COMMAND      CREATED         STATUS         PORTS     NAMES
06eb72c21805   fortune-clock:2.0   "clock.sh"   2 minutes ago   Up 3 seconds             clock
```

You can follow its logs again:

```bash
$> docker logs -f clock
It is Mon Dec 7 09:14:50 UTC 2026
 _________________________________
< So you're back... about time... >
 ---------------------------------
        \   ^__^
         \  (oo)\_______
            (__)\       )\/\
                ||----w |
                ||     ||
```

Stop following the logs with Ctrl-C.

You can **stop and remove** a container in one command by adding the `-f` or
`--force` option to `docker rm`. Beware that it will _not ask for confirmation_:

```bash
$> docker rm -f clock
clock
```

No containers should be running any more:

```bash
$> docker ps
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
```

### Run multiple containers

Since containers have isolated processes, networks and file systems, you can of course run more than
one at the same time:

```bash
$> docker run -d --name old-clock fortune-clock:1.0 clock.sh
25c9016ce01f93c3e073b568e256ae7f70223f6abd47bb6f4b31606e16a9c11e

$> docker run -d --name new-clock fortune-clock:2.0 clock.sh
4e367ffdda9829482734038d3eb71136d38320b6171dda31a5b287a66ee4b023
```

You can see that both are indeed running:

```bash
$> docker ps
CONTAINER ID   IMAGE               COMMAND      CREATED         STATUS         PORTS     NAMES
4e367ffdda98   fortune-clock:2.0   "clock.sh"   3 seconds ago   Up 3 seconds             new-clock
25c9016ce01f   fortune-clock:1.0   "clock.sh"   8 seconds ago   Up 8 seconds             old-clock
```

Each container is running based on the correct image, as you can see by their output:

```bash
$> docker logs old-clock
It is Mon Dec 7 09:39:18 UTC 2026
Too much is just enough.
                -- Mark Twain, on whiskey
...

$> docker logs new-clock
It is Mon Dec 7 09:40:36 UTC 2026
 ____________________________________
/ You have many friends and very few \
\ living enemies.                    /
 ------------------------------------
        \   ^__^
         \  (oo)\_______
            (__)\       )\/\
                ||----w |
                ||     ||
...
```

### Image layers

A Docker **image** is built up from a series of **layers**. Each layer contains
a set of differences from the layer before it:

![Docker: Image Layers](./images/layers.jpg)

You can list those layers by using the `docker inspect` command with an image
name or ID. Let's see what layers the `ubuntu` image has:

```bash
$> docker inspect ubuntu
...
  "RootFS": {
    "Type": "layers",
    "Layers": [
      "sha256:7a7d0d19fafadcb85b317f3e23c52c12dd5100897d20f23cd536d63beb297ec2",
      "sha256:7d3f3df3f042a22ef12760d577bf6b32dd20f38a64fa943c7fe2db6446446a17"
    ]
  },
...
```

Each layer is identified by a hash of its contents. Git does the same with the
files you commit: the same contents always have the same hash.

Let's check the layers of our first `fortune-clock:1.0` image:

```bash
$> docker inspect fortune-clock:1.0
...
  "RootFS": {
    "Layers": [
      "sha256:7a7d0d19fafadcb85b317f3e23c52c12dd5100897d20f23cd536d63beb297ec2",
      "sha256:7d3f3df3f042a22ef12760d577bf6b32dd20f38a64fa943c7fe2db6446446a17",
      "sha256:e53b43c8bd59dbb35d1eaafc4fdb2456609f4db0cec79965db7f73665c4de64f"
    ],
    "Type": "layers"
  },
...
```

Note that the layers are the same as the `ubuntu` image, with an additional one
at the end (starting with `e53b43c8b`). This additional layer contains the
changes we made compared to the original `ubuntu` image, i.e.:

- Update the package lists with `apt update`
- Install the `fortune` package with `apt install`
- Install `nano` or `vim`
- Create the `/usr/local/bin/clock.sh` script

The new hash (starting with `e53b43c8b`) is computed from these changes, and it
**uniquely identifies this layer**.

Take a look at the layers of our second `fortune-clock:2.0` image:

```bash
$> docker inspect fortune-clock:2.0
...
  "RootFS": {
    "Layers": [
      "sha256:7a7d0d19fafadcb85b317f3e23c52c12dd5100897d20f23cd536d63beb297ec2",
      "sha256:7d3f3df3f042a22ef12760d577bf6b32dd20f38a64fa943c7fe2db6446446a17",
      "sha256:e53b43c8bd59dbb35d1eaafc4fdb2456609f4db0cec79965db7f73665c4de64f",
      "sha256:2754544928b57bad96902bd459a04ff62c688ea7a6423b1920f3d201c675d702"
    ],
    "Type": "layers"
  },
...
```

Again, we see the same layers, including the `e53b43c8b` layer from the
`fortune-clock:1.0` image, and an additional layer (starting with `275454492`).
This layer contains the following changes we made based on the
`fortune-clock:1.0` image:

- Install the `cowsay` package with `apt install`
- Overwrite the `/usr/local/bin/clock.sh` script

### The top writable layer of containers

When you create a new container, you add a new **writable layer** on top of the
image's underlying layers. All changes made to the running container (i.e.
creating, modifying, deleting files) are written to this thin writable container
layer. When the container is deleted, the writable layer is also deleted, unless
it was committed to an image.

The layers belonging to the image used as a base for your container are never
modified–they are **read-only**. Docker uses a [union file system][union-fs] and
a [copy-on-write strategy][cow] to make it work:

- When you read a file, the union file system will look in all layers, from
  newest to oldest, and return the first version it finds.
- When you write to a file, the union file system will look for an older
  version, copy it to the top writable layer, and modify that copied version.
  Previous version(s) of the file in older layers still exist, but are "hidden"
  by the file system; only the most recent version is seen.

Multiple containers can therefore use the same read-only image layers, as they
only modify their own writable top layer:

![Docker: Sharing Layers](./images/sharing-layers.jpg)

### Total image size

What we've just learned about layers has several implications:

- You **cannot delete files from previous layers to reduce total image size**.
  Assume that an image's last layer contains a 1GB file. Creating a new
  container from that image, deleting that file, and saving that state as a new
  image will not reclaim that gigabyte. The total image size will still be the
  same, as the file is still present in the previous layer.

  This is also similar to a Git repository, where committing a file deletion
  does not reclaim its space from the repository's object database (as the file
  is still referenced by previous commits in the history).

- Since layers are read-only and incrementally built based on previous layers,
  **the size of common layers shared by several images is only taken up once**.

  If you take a look at the output of `docker images`, naively adding the
  displayed disk usages adds up to ~785MB, but that is **not** the size that is
  actually occupied by these images on your file system.

  ```bash
  $> docker images
  IMAGE                ID             DISK USAGE   CONTENT SIZE
  fortune-clock:1.0    a75b53428e21        260MB         74.6MB
  fortune-clock:2.0    2a68c54153c2        344MB         89.5MB
  hello-world:latest   1e4c05b897a7       22.6kB         10.3kB
  ubuntu:latest        a8417def3fc3        181MB         44.9MB
  ```

  Let's add the `-s` or `--size` option to `docker ps` to display the size of
  our containers' file systems:

  ```bash
  $> docker ps -as
  CONTAINER ID   IMAGE               COMMAND      CREATED          STATUS                        PORTS     NAMES              SIZE
  4e367ffdda98   fortune-clock:2.0   "clock.sh"   9 minutes ago    Up 9 minutes                            new-clock          4.1kB (virtual 254MB)
  25c9016ce01f   fortune-clock:1.0   "clock.sh"   9 minutes ago    Up 9 minutes                            old-clock          4.1kB (virtual 185MB)
  4b38e523336c   fortune-clock:1.0   "bash"       19 minutes ago   Exited (130) 15 minutes ago             peaceful_turing    70.2MB (virtual 256MB)
  e07f81d7941d   ubuntu              "bash"       27 minutes ago   Exited (130) 21 minutes ago             sweet_euclid       49.7MB (virtual 186MB)
  ```

  The `SIZE` column shows the size of the top writable container layer, and the
  total virtual size of all the layers (including the top one) in parentheses.
  If you look at the virtual sizes, you can see that:
  - The virtual size of the `sweet_euclid` container is 186MB, which corresponds
    to the uncompressed size of the `fortune-clock:1.0` image, since we committed
    that image based on that container's state.
  - Similarly, the virtual size of the `peaceful_turing` container is 256MB,
    which corresponds to the uncompressed size of the `fortune-clock:2.0` image.
  - The `old-clock` and `new-clock` containers also have nearly the same
    respective virtual sizes since they are based on the same images.

  Taking a look at the sizes of the top writable container layers, we can see
  that:
  - The size of the `sweet_euclid` container's top layer is 49.7MB. This
    corresponds to the space taken up by the package lists, the `fortune` and
    `nano/vim` packages and their dependencies, and the `clock.sh` script.

    The virtual size of 186MB corresponds to the 136MB of the uncompressed
    `ubuntu` base image, plus the 49.7MB of the top layer. As we've seen above,
    this is also the size of the `fortune-clock:1.0` image.

    You can check the uncompressed size of the `ubuntu` image by running a new
    container based on it with `docker run --name tmp-ubuntu ubuntu` and then
    running `docker ps -as` again:

    ```bash
    $> docker ps -as
    1d49f97ef21d  ubuntu  "/bin/bash"  2 seconds ago  Exited (0) 2 seconds ago  tmp-ubuntu  4.1kB (virtual 136MB)
    ...
    ```

  - The size of the `peaceful_turing` container's top layer is 70.2MB. This
    corresponds to the space taken up by the `cowsay` package and its
    dependencies, and the new version of the `clock.sh` script.

    The virtual size of 256MB corresponds to the 186MB of the
    `fortune-clock:1.0` base image, plus the 70.2MB of the top layer. As we've
    seen above, this is also the size of the `fortune-clock:2.0` image.

  - The size of the `old-clock` and `new-clock` containers' top layers is 4.1kB,
    since almost no file was modified in these containers. Their virtual size
    correspond to their base images' size.

  Using all that we've learned, we can determine the total size taken up on your
  machine's file system:
  - The 136MB of the `ubuntu` image's layers, even though they are used by 3
    images (the `ubuntu` image itself and the `fortune-clock:1.0` and
    `fortune-clock:2.0` images), are taken up only once.
  - Similarly, the 49.7MB of the `fortune-clock:1.0` image's additional layer
    are taken up only once, even though the layer is used by 2 images (the
    `fortune-clock:1.0` image itself and the `fortune-clock:2.0` image).
  - Finally, the 70.2MB of the `fortune-clock:2.0` image's additional layer are
    also taken up once.

  Adding these up, the uncompressed layers of the `ubuntu`, `fortune-clock:1.0`
  and `fortune-clock:2.0` images take up about 256MB.

  Docker also keeps a compressed copy of each layer. Their size is in the
  `CONTENT SIZE` column of `docker images`, and the `DISK USAGE` column is the
  sum of both: for the `ubuntu` image, 136MB of uncompressed layers plus 44.9MB of
  compressed layers is 181MB. The compressed layers are shared between images
  too, so those of `fortune-clock:2.0`, 89.5MB, include those of the two other
  images.

  Therefore, all these images and the containers based on them take up only
  about 345MB of space on your file system (256MB + 89.5MB), not 785MB.
  Basically, it's the same size as the `fortune-clock:2.0` image, since it
  re-uses the `fortune-clock:1.0` and `ubuntu` images' layers, and the
  `fortune-clock:1.0` image also re-uses the `ubuntu` image's layers.

  The `hello-world` image takes up some additional space on your file system,
  since it has no layers in common with any of the other images.

## Dockerfile

Manually starting containers, making changes and committing images is all well
and good, but is **prone to errors and not reproducible**.

Docker can build images automatically by reading the instructions from a
[Dockerfile][dockerfile]. A Dockerfile is a text document that contains all the
commands a user could call on the command line to assemble an image. Using the
`docker build` command, users can create an **automated build** that executes
several command line instructions in succession.

### The `docker build` command

This `docker build <context>` command builds an image from a **Dockerfile** and
a **context**. The build's context is the set of files at a specified path on
your file system. For example, running `docker build /foo` would expect to find
a Dockerfile at the path `/foo/Dockerfile`, and would use the entire contents of
the `/foo` directory as the build context.

The build is run by the Docker daemon, not by the CLI. The first thing a build
process does is **send the entire context (recursively) to the daemon**. In most
cases, it's best to start with an empty directory as context and keep your
Dockerfile in that directory. Add only the files needed for building the
Dockerfile.

{% note type: warning %}

Do not use your root directory, `/`, as the build context as it causes the build
to transfer the entire contents of your hard drive to the Docker daemon.

{% endnote %}

To ignore some files in the build context, use a [`.dockerignore`
file][docker-ignore] (similar to a `.gitignore` file).

### Format

The format of a Dockerfile is:

```
# Comment
INSTRUCTION arguments...
INSTRUCTION arguments...
```

You can find all available instructions, such as `FROM` and `RUN`, in the
[Dockerfile reference][dockerfile]. Many correspond to arguments or options of
the Docker commands that we've used. For example, the `FROM` instruction
corresponds to the `<image>` argument of the `docker run IMAGE [command...]`
command, and specifies what base image to use.

### Build an image from a Dockerfile

Here's what a Dockerfile for the previous tutorial would look like:

```bash
FROM ubuntu

RUN apt update
RUN apt install -y fortune
RUN apt install -y cowsay

COPY clock.sh /usr/local/bin/clock.sh

RUN chmod +x /usr/local/bin/clock.sh
```

It basically **replicates what we have done manually** with Dockerfile
instructions:

- The [`FROM ubuntu` instruction][dockerfile-from] starts the build process from
  the `ubuntu` base image.
- The [`RUN apt update` instruction][dockerfile-run] executes the `apt update`
  command like we did before.
- The next two `RUN` instructions install the `fortune` and `cowsay` packages,
  also like we did before.
- The [`COPY <src> <dest>` instruction][dockerfile-copy] copies a file from the
  build context into the file system of the container. In this case, we copy the
  `clock.sh` file in the build context to the `/usr/local/bin/clock.sh` path in
  the container.
- The final `RUN` instruction makes the script executable.

Create a `fortune-clock` directory in your projects folder and add the above
Dockerfile to it. Also copy the final version of the `clock.sh` script into that
directory:

```bash
#!/bin/bash
trap "exit" SIGTERM SIGHUP SIGINT EXIT
while true; do
  echo It is $(date)
  /usr/games/fortune | /usr/games/cowsay
  echo
  sleep 5
done
```

Run the following build command. The `-t` or `--tag REPO:TAG` option indicates
that we want to tag the image like we did when we were using the `docker commit`
command. The last argument, `.`, indicates that the build context is the current
directory:

```bash
$> docker build -t fortune-clock:3.0 .
[+] Building 10.0s (11/11) FINISHED
 => [internal] load build definition from Dockerfile
 => => transferring dockerfile: 197B
 => [internal] load metadata for docker.io/library/ubuntu:latest
 => [internal] load .dockerignore
 => => transferring context: 2B
 => [1/6] FROM docker.io/library/ubuntu:latest@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd
 => => resolve docker.io/library/ubuntu:latest@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd
 => [internal] load build context
 => => transferring context: 187B
 => [2/6] RUN apt update
 => [3/6] RUN apt install -y fortune
 => [4/6] RUN apt install -y cowsay
 => [5/6] COPY clock.sh /usr/local/bin/clock.sh
 => [6/6] RUN chmod +x /usr/local/bin/clock.sh
 => exporting to image
 => => exporting layers
 => => exporting manifest sha256:5867014007a63d07def3edcfc4c8bf45d72f18c0675c7ff8525be16a58b0bab9
 => => exporting config sha256:f7ea8e78bec22fece1075ec8ca2c7c70e2d1c4262c9d3a82cc530377dd16f483
 => => exporting attestation manifest sha256:2da96d5643b2b4fc51f545f31d05f2a57a185104c2c4fcb37af7b8da2e723e7b
 => => exporting manifest list sha256:79a8b6b0074b3d0fd02e620ab871267c847e354ce688b3093cd5e11a82ea904b
 => => naming to docker.io/library/fortune-clock:3.0
 => => unpacking to docker.io/library/fortune-clock:3.0
```

As you can see, Docker:

- **Uploaded the build context** (i.e. the contents of the `fortune-clock` directory) to the Docker
  daemon.
- **Ran each instruction** in the Dockerfile **one by one**, creating an intermediate container each
  time, based on the previous state.
- **Created an image** with the final state, and the specified tag (i.e. `fortune-clock:3.0`).

You can see that new image in the list of images:

```bash
$> docker images
IMAGE                ID             DISK USAGE   CONTENT SIZE
fortune-clock:1.0    a75b53428e21        260MB         74.6MB
fortune-clock:2.0    2a68c54153c2        344MB         89.5MB
fortune-clock:3.0    79a8b6b0074b        343MB         88.9MB
hello-world:latest   1e4c05b897a7       22.6kB         10.3kB
ubuntu:latest        a8417def3fc3        181MB         44.9MB
```

You can also run a container based on it like we did before:

```bash
$> docker run --rm fortune-clock:3.0 clock.sh
It is Mon Dec 7 12:10:16 UTC 2026
 _____________________________________
/ Today is National Existential Ennui \
\ Awareness Day.                      /
 -------------------------------------
        \   ^__^
         \  (oo)\_______
            (__)\       )\/\
                ||----w |
                ||     ||
```

Use Ctrl-C to stop it.

Let's take a look at that new image's layers:

```bash
$> docker inspect fortune-clock:3.0
...
  "RootFS": {
    "Type": "layers",
    "Layers": [
      "sha256:7a7d0d19fafadcb85b317f3e23c52c12dd5100897d20f23cd536d63beb297ec2",
      "sha256:7d3f3df3f042a22ef12760d577bf6b32dd20f38a64fa943c7fe2db6446446a17",
      "sha256:0a1603a07ae78ab4628b0627d2bbb373895885edc20457c77eb7550bb5bd215d",
      "sha256:0416ca44c9cbc04f567e7e442e4eb011c84a88602bb43820d248278b6042507c",
      "sha256:7a8057f54bd53492d2be29cf6a3cc0a7c0ec8a9df20dc3968fe3351a04937ee7",
      "sha256:ad83877ae9b8f89e0e922c5ce3b7abfdca4f0592f3f67a73b40eb4aa8c202dfd",
      "sha256:4a1eac1cb9ba39ad6376285ef068f71a9724c56fc1710e12ea5785c98683bae5"
    ]
  },
...
```

The first two layers (starting with `7a7d0d19f` and `7d3f3df3f`) are the same as
before, since they are the `ubuntu` image's layers. The last 5 layers, however, are new.

Basically, Docker created **one layer for each instruction in the Dockerfile**.
Since we have 4 `RUN` instructions and 1 `COPY` instruction in the Dockerfile we
used, there are 5 additional layers.

### Build cache

Re-run the same build command:

```bash
$> docker build -t fortune-clock:3.0 .
[+] Building 0.1s (11/11) FINISHED
 => [internal] load build definition from Dockerfile
 => => transferring dockerfile: 197B
 => [internal] load metadata for docker.io/library/ubuntu:latest
 => [internal] load .dockerignore
 => => transferring context: 2B
 => [1/6] FROM docker.io/library/ubuntu:latest@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd
 => => resolve docker.io/library/ubuntu:latest@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd
 => [internal] load build context
 => => transferring context: 30B
 => CACHED [2/6] RUN apt update
 => CACHED [3/6] RUN apt install -y fortune
 => CACHED [4/6] RUN apt install -y cowsay
 => CACHED [5/6] COPY clock.sh /usr/local/bin/clock.sh
 => CACHED [6/6] RUN chmod +x /usr/local/bin/clock.sh
 => exporting to image
 => => exporting layers
 => => exporting manifest sha256:5867014007a63d07def3edcfc4c8bf45d72f18c0675c7ff8525be16a58b0bab9
 => => exporting config sha256:f7ea8e78bec22fece1075ec8ca2c7c70e2d1c4262c9d3a82cc530377dd16f483
 => => exporting attestation manifest sha256:2c9dad9bfb6f80df69eab4a4bd74166db6d9e01865f388c728ba92f7605a9de8
 => => exporting manifest list sha256:a40727245f73ffe77836d42afc5c627dd2b07361b50a28aea8b105ec774ac823
 => => naming to docker.io/library/fortune-clock:3.0
 => => unpacking to docker.io/library/fortune-clock:3.0
```

It was much faster this time. As you can see by the `CACHED` indications in the
output, Docker is keeping a **cache of the previously built layers**. Since you
have not changed the instructions in the Dockerfile or any file in the build
context, it assumes that the result will be the same and reuses the same already
committed layer.

Make a change to the `clock.sh` script in the `fortune-clock` directory. For
example, add a new line or a comment:

```bash
#!/bin/bash
trap "exit" SIGTERM SIGHUP SIGINT EXIT

# TODO: add new lines or a comment here!

# Print the date and a fortune every 5 seconds.
while true; do
  echo It is $(date)
  /usr/games/fortune | /usr/games/cowsay
  echo
  sleep 5
done
```

Re-run the same build command:

```bash
$> docker build -t fortune-clock:3.0 .
[+] Building 0.2s (11/11) FINISHED
 => [internal] load build definition from Dockerfile
 => => transferring dockerfile: 197B
 => [internal] load metadata for docker.io/library/ubuntu:latest
 => [internal] load .dockerignore
 => => transferring context: 2B
 => [1/6] FROM docker.io/library/ubuntu:latest@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd
 => => resolve docker.io/library/ubuntu:latest@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd
 => [internal] load build context
 => => transferring context: 278B
 => CACHED [2/6] RUN apt update
 => CACHED [3/6] RUN apt install -y fortune
 => CACHED [4/6] RUN apt install -y cowsay
 => [5/6] COPY clock.sh /usr/local/bin/clock.sh
 => [6/6] RUN chmod +x /usr/local/bin/clock.sh
 => exporting to image
 => => exporting layers
 => => exporting manifest sha256:41fbf0106dc0b748a986ec2252cdbbb7c947194aec649f19832c8f19ffa0fcf4
 => => exporting config sha256:1ccf1d11c87a871045cd0dc8511f4ccb9684004cbb31ac794162857d7b1cb6d6
 => => exporting attestation manifest sha256:672f2ac05b262c097ee684a8bbaf7778994b73a4d445879f498f07de9cc5799a
 => => exporting manifest list sha256:0368c86739ba24f8539385cee9b0f8a00bf89a5f0cd3ea22b946a23b53106521
 => => naming to docker.io/library/fortune-clock:3.0
 => => unpacking to docker.io/library/fortune-clock:3.0
```

Docker is still using its cache for the first 3 commands (the `apt update` and
the installation of the `fortune` and `cowsay` packages), since they are
executed before the `clock.sh` script is copied, and are therefore not affected
by the change. Therefore the build is still nearly instantaneous.

The `COPY` instruction is executed **without cache**, however, since Docker
detects that **the `clock.sh` script has changed**.

Consequently, **all further instructions** after that `COPY` **cannot use the
cache**, since the state upon which they are based has changed. Therefore, the
last `RUN` instruction also does not use the cache.

## Debugging containers

A very useful command to debug containers is `docker exec <container>
<command...>`. It executes a command **in a running container**.

For example, let's say you want to check what's in the `/usr/local/bin`
directory in the `new-clock` container (assuming it's still running):

```bash
$> docker exec new-clock ls -la /usr/local/bin
total 12
drwxr-xr-x 1 root root 4096 Dec  7 08:59 .
drwxr-xr-x 1 root root 4096 Nov 23 15:53 ..
-rwxr-xr-x 1 root root  150 Dec  7 08:59 clock.sh
```

You can execute any available command, including a full shell (if there is one
in your container's file system). For example, let's run a shell in the
`new-clock` container:

```bash
$> docker exec -it new-clock bash
root@4e367ffdda98:/#
```

You're now in the container! You can run any command you want:

```bash
root@4e367ffdda98:/# echo hello from $(hostname)
hello from 4e367ffdda98

root@4e367ffdda98:/# /usr/games/fortune
Do nothing unless you must, and when you must act -- hesitate.
```

Run `exit` once you're done:

```bash
root@4e367ffdda98:/# exit
```

### Ephemeral containers

You could make changes to a running container using `docker exec`, but that's
considered a bad practice.

Containers produced by your Dockerfiles should be as **ephemeral** as possible.
By "ephemeral", we mean that they can be **stopped and destroyed** and a **new
one built and put in place** with an **absolute minimum of setup and
configuration**. You shouldn't have to perform additional manual changes in a
container once it's started.

You may want to take a look at the [Processes][12factor-processes] section of
the [12 Factor app methodology][12factor] to get a feel for the motivations of
running containers in such a stateless fashion.

## References

- [What is Docker?][what-is-docker]
- [What is a Container?][what-container]
- [Docker Security][docker-security]
- [Dockerfile Reference][dockerfile]
  - [Best Practices for Writing Dockerfiles](https://docs.docker.com/develop/develop-images/dockerfile_best-practices/)
  - [Trapping Signals in Docker Containers](https://medium.com/@gchudnov/trapping-signals-in-docker-containers-7a57fdda7d86)
- [The Twelve-Factor App][12factor]

## Appendix: multi-stage builds

Some applications must be **compiled** before they can run, with tools that they
no longer need once compiled. A **multi-stage build** keeps these tools out of
the final image.

Take this small Java program, in a file named `Hello.java`:

```java
public class Hello {
  public static void main(String[] args) {
    System.out.println("Hello from Java " + Runtime.version().feature());
  }
}
```

This Dockerfile compiles it with `javac`, the Java compiler, then runs it with
`java`:

```dockerfile
FROM eclipse-temurin:25-jdk

WORKDIR /hello
COPY Hello.java ./
RUN javac Hello.java

CMD ["java", "Hello"]
```

It works, but the image contains the whole Java Development Kit (JDK), including
the compiler, as well as the source code. Running the program only takes
`Hello.class`, the file produced by the compiler, and the Java Runtime
Environment (JRE).

A Dockerfile can have several `FROM` instructions. Each one starts a new
**stage**, from its own base image, and **only the last stage ends up in the
final image**:

```dockerfile highlight_lines="2,9"
# Stage 1: compile the program with the JDK.
FROM eclipse-temurin:25-jdk AS build

WORKDIR /hello
COPY Hello.java ./
RUN javac Hello.java

# Stage 2: run the compiled program with the JRE.
FROM eclipse-temurin:25-jre

WORKDIR /hello
COPY --from=build /hello/Hello.class ./

CMD ["java", "Hello"]
```

- `AS build` gives a name to the first stage.
- `COPY --from=build` copies a file from that stage, instead of from the build
  context.

Both images do the same thing when you run them, but the second one is smaller.
This is the first Dockerfile built as `hello-java:1.0`, and the second one as
`hello-java:2.0`:

```bash
$> docker images hello-java
IMAGE            ID             DISK USAGE   CONTENT SIZE
hello-java:1.0   94b83798e9d8        610MB          149MB
hello-java:2.0   b9d93a18e5fb        493MB          115MB
```

A smaller image is faster to download. It is also safer: a compiler that is not
in the image is of no use to an attacker who gets into the container.

Read [Docker's documentation on multi-stage builds][docker-multi-stage] to learn
more.

[12factor]: https://12factor.net
[12factor-processes]: https://12factor.net/processes
[alpine]: https://alpinelinux.org
[alpine-size]: https://news.ycombinator.com/item?id=10782897
[bash]: https://en.wikipedia.org/wiki/Bash_(Unix_shell)
[cow]: https://en.wikipedia.org/wiki/Copy-on-write
[docker-desktop]: https://www.docker.com/products/docker-desktop/
[docker-ignore]: https://docs.docker.com/engine/reference/builder/#dockerignore-file
[docker-multi-stage]: https://docs.docker.com/build/building/multi-stage/
[docker-security]: https://docs.docker.com/engine/security/security/
[dockerfile]: https://docs.docker.com/engine/reference/builder/
[dockerfile-copy]: https://docs.docker.com/reference/dockerfile/#copy
[dockerfile-from]: https://docs.docker.com/reference/dockerfile/#from
[dockerfile-run]: https://docs.docker.com/reference/dockerfile/#run
[fortune]: https://en.wikipedia.org/wiki/Fortune_(Unix)

[hcw-booting]: {% link chapters/411-how-a-computer-works/subject.md %}#booting
[hcw-instruction-sets]: {% link chapters/411-how-a-computer-works/subject.md %}#different-instruction-sets
[hcw-os]: {% link chapters/411-how-a-computer-works/subject.md %}#what-the-operating-system-does
[hub]: https://hub.docker.com
[hub-alpine]: https://hub.docker.com/_/alpine/
[hub-explore]: https://hub.docker.com/explore/
[hub-ubuntu]: https://hub.docker.com/_/ubuntu/
[ubuntu]: https://www.ubuntu.com
[union-fs]: https://en.wikipedia.org/wiki/UnionFS
[what-container]: https://www.docker.com/resources/what-container/
[what-is-docker]: https://docs.docker.com/get-started/docker-overview/
