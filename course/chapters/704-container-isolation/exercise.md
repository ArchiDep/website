---
title: Explore container isolation
excerpt_separator: <!-- more -->
---

A container has its own network and its own files. These three short exercises
let you see for yourself what that means, and how to connect what is isolated.
They are independent of each other.

{% callout type: exercise %}

Do this exercise on your local machine (in the WSL on Windows). Make sure Docker
Desktop is running.

{% endcallout %}

<!-- more -->

**Recommended reading**

- [Docker Isolation]({% link chapters/703-docker-isolation/subject.md %})

## :exclamation: Two containers, one port

Run two nginx containers in the background:

```bash
$> docker run -d --name web1 nginx:1.30
$> docker run -d --name web2 nginx:1.30
```

In each container, nginx listens on port 80. You have learned that only one
process can listen on a port. Are both containers running? Check with `docker
ps`.

{% solution title: "Check your answer", emoji: thinking, reveal: always %}

Yes, both are running:

```bash
$> docker ps
CONTAINER ID   IMAGE        COMMAND                  CREATED          STATUS          PORTS     NAMES
5d1b7c1f5b0e   nginx:1.30   "/docker-entrypoint.…"   5 seconds ago    Up 4 seconds    80/tcp    web2
c8e1a1f0a3d2   nginx:1.30   "/docker-entrypoint.…"   10 seconds ago   Up 9 seconds    80/tcp    web1
```

Each container has its own network, with its own IP address and its own ports.
Port 80 of `web1` and port 80 of `web2` are two different ports.

{% endsolution %}

Remove both containers:

```bash
$> docker rm -f web1 web2
```

You will now run them again, and publish port 80 of each container on port 3000
of your machine. What do you think will happen?

```bash
$> docker run -d --name web1 -p 3000:80 nginx:1.30
$> docker run -d --name web2 -p 3000:80 nginx:1.30
```

{% solution title: "Check your answer", emoji: thinking, reveal: always %}

The first container starts, but not the second one:

```
docker: Error response from daemon: failed to set up container networking: ...
Bind for 0.0.0.0:3000 failed: port is already allocated
```

Port 3000 is a port of your machine, not of a container. There is only one, and
`web1` already has it. You could publish `web2` on another port, such as 3001.

{% endsolution %}

Remove both containers again. Docker created the second one, even though it could
not start it:

```bash
$> docker rm -f web1 web2
```

## :exclamation: Two containers, two file systems

Run two containers from the same image again:

```bash
$> docker run -d --name web1 nginx:1.30
$> docker run -d --name web2 nginx:1.30
```

Run a shell in the first one, and write a file:

```bash
$> docker exec -it web1 bash
root@c8e1a1f0a3d2:/# echo 42 > /tmp/answer.txt
root@c8e1a1f0a3d2:/# cat /tmp/answer.txt
42
root@c8e1a1f0a3d2:/# exit
```

When you opened [two shells on your server][two-shells], a file was how you got a
value from one shell to the other. What will this command display in the second
container?

```bash
$> docker exec web2 cat /tmp/answer.txt
```

{% solution title: "Check your answer", emoji: thinking, reveal: always %}

```bash
$> docker exec web2 cat /tmp/answer.txt
cat: /tmp/answer.txt: No such file or directory
```

Your two shells were isolated processes, but they saw the same files. The
processes of two containers do not: each container has its own file system, even
when both are created from the same image.

{% endsolution %}

Remove both containers:

```bash
$> docker rm -f web1 web2
```

To share files, two containers can use the same [volume][volumes]. Run both
containers again, but this time, mount a volume named `answers` in the `/shared`
directory of each one:

```bash
$> docker run -d --name web1 -v answers:/shared nginx:1.30
$> docker run -d --name web2 -v answers:/shared nginx:1.30
```

Write the answer to the shared directory in the first container:

```bash
$> docker exec -it web1 bash
root@7f0c2b9d41aa:/# echo 42 > /shared/answer.txt
root@7f0c2b9d41aa:/# exit
```

Read it in the second one:

```bash
$> docker exec web2 cat /shared/answer.txt
42
```

This time, the second container sees the file: `/shared` is the same directory in
both.

Now remove both containers. Is the answer lost? Run a third container with the
same volume to find out:

```bash
$> docker rm -f web1 web2
$> docker run --rm -v answers:/shared nginx:1.30 cat /shared/answer.txt
```

{% solution title: "Check your answer", emoji: thinking, reveal: always %}

It displays `42`. The volume is not part of any container, so it was not removed
with them.

{% endsolution %}

Remove the volume:

```bash
$> docker volume rm answers
```

## :exclamation: Call me by my name

Run two containers without specifying a network:

```bash
$> docker run -d --name web1 nginx:1.30
$> docker run -d --name web2 nginx:1.30
```

From `web2`, request the page served by `web1`, using its name:

```bash
$> docker exec web2 curl http://web1
...
curl: (6) Could not resolve host: web1
```

Both containers are in the same network, the default bridge network. Why does it
not work?

{% solution title: "Check your answer", emoji: thinking, reveal: always %}

On the default bridge network, containers can reach each other by IP address, but
not by name. Docker only provides a DNS server on the networks you create.

{% endsolution %}

Remove both containers:

```bash
$> docker rm -f web1 web2
```

The names work on a [network that you have created][networks]. Create one named
`cafe`, and run both containers again in that network:

```bash
$> docker network create cafe
$> docker run -d --name web1 --network cafe nginx:1.30
$> docker run -d --name web2 --network cafe nginx:1.30
```

Make the same request as before. It now works:

```bash
$> docker exec web2 curl http://web1
...
<h1>Welcome to nginx!</h1>
...
```

Can you open `http://web1` in your browser?

{% solution title: "Check your answer", emoji: thinking, reveal: always %}

No. Your browser is not in the `cafe` network, so it does not use Docker's DNS
server, and does not know what `web1` is. To reach a container from your browser,
you still have to publish a port.

{% endsolution %}

Remove the containers and the network:

```bash
$> docker rm -f web1 web2
$> docker network rm cafe
```

## :checkered_flag: What have I done?

You have seen where the walls around a container are, and how to open them.

**Each container has its own ports.** Several containers can listen on the same
port without conflict. The ports you publish are those of your machine, and there
is only one of each.

**Each container has its own files**, even when several are created from the same
image. A volume lives outside of the containers: several can share it, and it
outlives them.

**Containers in the same network can communicate.** On a network you create, the
name of a container is also its address.

An application and its database can therefore run in two containers, with their
own network to communicate and a volume to keep the data.

[networks]: {% link chapters/703-docker-isolation/subject.md %}#create-isolated-networks
[two-shells]: {% link chapters/412-watch-your-processes/exercise.md %}#two-shells-two-memories
[volumes]: {% link chapters/703-docker-isolation/subject.md %}#using-volumes
