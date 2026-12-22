# Test Matter

This guide describes the concepts you must know for this course's written
evaluation. It also indicates what you do not need to remember by heart. It is
not a summary of the course: use it to find out what to revise in the subjects,
slides and exercises.

In all chapters of this course, any green notes/boxes marked "More information"
or "Would you like to know more?", and any sections marked "Appendix" at the
end, are extra material for those interested in learning more. They are not part
of the evaluation.

<!-- START doctoc generated TOC please keep comment here to allow auto update -->
<!-- DON'T EDIT THIS SECTION, INSTEAD RE-RUN doctoc TO UPDATE -->

- [Plan](#plan)
  - [Introduction](#introduction)
  - [Version Control](#version-control)
  - [Security](#security)
  - [Basic Deployment](#basic-deployment)
  - [Advanced Deployment](#advanced-deployment)
  - [Automated Deployment](#automated-deployment)
  - [Docker Deployment](#docker-deployment)
  - [Managed Deployment](#managed-deployment)
- [Exercises](#exercises)
- [Architecture](#architecture)

<!-- END doctoc generated TOC please keep comment here to allow auto update -->

## Plan

### Introduction

- [Command line](https://archidep.ch/course/101-command-line/)

  You must know:
  - What a command line interface is and why it is still used today.
  - The difference between a terminal, a shell and a command.
  - What a command is, and general command syntax (arguments, options and
    values).
  - What the root directory, the home directory and the working directory are.
  - What the Unix paths `.`, `..`, `~` and `/` are.
  - The difference between a relative and an absolute path.
  - What the following commands do and their basic syntax (not their options):
    `cd`, `ls`, `pwd`, `touch`, `mkdir`, `echo`, `cat`.
  - What a hidden file is.
  - What the `PATH` is and how it works.

  You do not need to know:
  - The history of computer interfaces.
  - How to install the Windows Subsystem for Linux (WSL).
  - Vim or nano usage.
  - The options of particular commands.
  - The syntax used in manuals to describe commands.

- [Secure Shell (SSH)](https://archidep.ch/course/103-ssh/)

  You must know:
  - What SSH is and what it is used for.
  - What an SSH client and an SSH server are, and on which machine the commands
    you type are executed.
  - The fact that establishing the secure channel and authenticating are 2
    separate processes.
  - The basic syntax of the SSH command: `ssh user@hostname`.
  - The difference between password authentication and public key
    authentication, and how to use a private and public key pair in the
    context of SSH authentication.
  - The advantages of public key authentication over password authentication.
  - What a digital signature is in principle, and what the role of the private
    and public key are when creating and verifying digital signatures.
  - What the `authorized_keys` file is for.
  - What a private key's passphrase is for.
  - What a Man-in-the-Middle (MitM) attack is in principle (not the specific
    attacks described in the slides).
  - What you must do when SSH warns you that the authenticity of a host cannot
    be established the first time you connect to a server, and why.

  You do not need to know:
  - How various cryptographic techniques are used to establish SSH's secure
    channel (e.g. symmetric encryption, Diffie-Hellman key exchange, forward
    secrecy, hash functions).
  - What the known hosts file is.
  - The syntax of the `scp`, `ssh-keygen` and `ssh-copy-id` commands.
  - How to use an SSH agent.

### Version Control

- [Version control with Git](https://archidep.ch/course/201-git/)

  You must know:
  - What version control is.
  - What Git is and what its basic components are
    (the Git directory, the staging area and the working directory).
  - What a commit is: what information it records, and which other Git objects it
    points to.
  - The basic Git workflow.
  - What Git branching is and why it is useful.
  - That any repository has a main branch (usually called `main` or `master`).
  - What `HEAD` is.
  - What happens to your files when you switch branches.
  - What a divergent history is.
  - The difference between a fast-forward and a three-way merge.
  - The purpose (but not the syntax or options) of the main Git subcommands:
    - `git init`
    - `git status`
    - `git add`
    - `git diff`
    - `git commit`
    - `git log`
    - `git branch`
    - `git switch`
    - `git merge`
  - How to ignore files with Git, and which files should be ignored.

  You do not need to know:
  - Other Git subcommands and their syntax.
  - How to undo things with Git.
  - How Git computes hashes or stores its objects in the Git directory.

- [Collaborating with Git](https://archidep.ch/course/203-git-collaborating/)

  You must know:
  - What a Git remote is.
  - The difference between Git and GitHub.
  - What a fork is.
  - The purpose (but not the syntax or options) of the Git subcommands used to
    work with remotes:
    - `git clone`
    - `git push`
    - `git fetch`
    - `git pull`
  - The difference between fetching and pulling.
  - Why GitHub may refuse a push, and what to do about it.
  - What a merge conflict is, when it occurs, and how to resolve it in principle.

  You do not need to know:
  - The precise syntax of the Git subcommands.
  - The syntax of conflict markers.
  - The exact error messages of a refused push.
  - How to configure SSH keys or a repository on GitHub.

### Security

- [Security](https://archidep.ch/course/301-security/)

  You must know:
  - What the goal of the OWASP organization is.
  - That the OWASP Top 10 exists and that it lists the ten most critical web
    application security risks.
  - Why an application must never blindly trust the input it receives.

  You do not need to know:
  - The list of risks in the OWASP Top 10 or their details.
  - The specific attacks demonstrated on Guess It.

- [The Image Gallery](https://archidep.ch/course/302-image-gallery/)

  You must know:
  - How much a system can be compromised through a security flaw in a web
    application, depending on the user the application runs as.
  - Why it is not a good idea to run a web application (or any application in
    general) as `root`.

  You do not need to know:
  - The specific attack used in the demonstration.

### Basic Deployment

- [Cloud computing](https://archidep.ch/course/401-cloud-computing/)

  You must know:
  - What a client and a server are.
  - The difference between types of web hosting
    (shared hosting, dedicated hosting and virtual hosting).
  - What virtualization and a virtual machine are, and what a hypervisor does in
    principle.
  - What cloud computing is and why it is useful.
  - What a public cloud is.
  - What the 3 most popular cloud service models are (IaaS, PaaS and SaaS), what
    the differences between them are, and what their advantages and
    disadvantages are.
  - What the provider manages and what you must manage yourself with each of
    these service models.
  - What Linux is and how it relates to Unix.
  - What a Linux distribution is, and that Ubuntu is one.

  You do not need to know:
  - The FaaS service model.
  - The names and prices of the cloud providers' offers.
  - The history of Unix or Linux distributions.

- [Unix basics & administration](https://archidep.ch/course/402-unix-basics/)

  You must know:
  - That Linux uses a case-sensitive file system by default.
  - That Unix-like systems use a rooted file system and that the path of the
    root directory is `/`.
  - What users, groups and the superuser are in a Unix-like system.
  - That a user can represent a person or a service, and why services have their
    own users.
  - Why you should not log in as `root`.
  - How file permissions are represented (`r`, `w`, `x` and the concept of
    owner, group and others).
  - What each permission allows on a file, and what it allows on a directory.
  - How the system decides whether the permissions of the owner, of the group or
    of others apply to a user who accesses a file.
  - Who can change the permissions of a file.
  - What the `sudo` command does and who can use it.
  - What the `/etc/sudoers` file is in principle (not its syntax).
  - What the `chmod` and `chown` commands are in principle (not their syntax
    or options).

  You do not need to know:
  - The various types of file systems.
  - How to mount volumes, or what the `/etc/fstab` file is.
  - The `df` command, common Unix directories or Unix file types.
  - The syntax of the `/etc/sudoers` file.
  - The `su` command.
  - Unix user database files or user management commands.
  - The syntax of the `chmod` and `chown` commands (e.g. symbolic and octal
    modes).

- [Unix networking](https://archidep.ch/course/406-unix-networking/)

  You must know:
  - What HTTP and TCP are and how they are related.
  - What an IP address and a port are, and how they are related to TCP.
  - What it means for a process to listen on a port, and what a client needs to
    connect to it.
  - That only one process can listen on a given port of an address.
  - The difference between a public and a private IP address, and why your server
    has both.
  - That there are address spaces reserved for private networks (you do not
    need to remember which addresses).
  - What the hostname `localhost` and the IP address `127.0.0.1` are, and which
    machine they refer to.
  - The difference between listening on `127.0.0.1` and listening on all
    addresses (`0.0.0.0`).
  - What the standard HTTP(S) ports are (80 and 443).
  - What a well-known port or system port is, and who can listen on one.
  - That your cloud provider's firewall can prevent a port of your server from
    being reached from the Internet.

  You do not need to know:
  - The history of the Internet.
  - The OSI model and the numbers of its layers.
  - IP networks, subnetworks (including CIDR notation and netmasks) or network
    address translation.
  - IPv6 or UDP.
  - The list of registered port numbers (except ports 80 and 443).
  - The syntax of an HTTP request.
  - How a firewall works or how to configure one.
  - The Unix networking commands (`ip`, `ping`, `ss`, `nc`, etc).

- [Unix processes](https://archidep.ch/course/408-unix-processes/)

  You must know:
  - What a process is, and the difference between a program and a process.
  - What a process ID is.
  - What a parent process is, and what the init process is.
  - What an exit status is and what the difference is between an exit status of
    zero and a non-zero exit status.
  - What the three standard streams are (standard input, standard output and
    standard error).
  - That the standard streams of a process can be redirected, for example to a
    file.
  - What a Unix pipeline is and the syntax used to pipe commands together (`|`).

  You do not need to know:
  - The `ps`, `top`, `htop` and `free` commands.
  - The meaning of a particular program's non-zero exit statuses.
  - How to retrieve the exit status from the shell or from code.
  - The redirection operators (e.g. `>`, `>>`, `2>` and `<`) and file descriptor
    numbers.
  - The commands used in the [Unix
    plumbing](https://archidep.ch/course/409-unix-plumbing/) and [Watch your
    processes](https://archidep.ch/course/412-watch-your-processes/) exercises.

- [How a computer works](https://archidep.ch/course/411-how-a-computer-works/)

  You must know:
  - What a bit and a byte are, and that the program reading the bits decides
    what they mean.
  - How to convert a whole number between binary and decimal.
  - How to add two numbers, in binary or in decimal.
  - What a processor (CPU) is in principle: an electrical circuit that executes
    a program's instructions.
  - The difference between memory (RAM) and storage, and that a program's
    instructions are copied into memory before they are executed.
  - That booting is a chain of programs, the last two of which are the kernel
    and, on Linux, the init process.
  - What the operating system does: running programs as isolated processes,
    hiding the hardware behind system calls (files, the network), and deciding
    who can do what.
  - How isolated processes can communicate: files, pipes, the network (sockets)
    and shared memory.
  - Which computer each process of a deployment runs on, and in which memory.

  You do not need to know:
  - How switches, relays and logic gates work, or what the gate symbols look
    like.
  - The demonstrated machine: its components, its instruction set and how it
    runs a program.
  - Compilers, interpreters, and the building blocks of programs (sequence,
    selection and iteration).
  - The other stages of booting and the names of their programs.
  - Character tables (ASCII, UTF-8) and color encodings.
  - Concurrency, parallelism and how processes share the processor's cores.
  - The history of computer hardware.

### Advanced Deployment

- [Twelve-factor app](https://archidep.ch/course/502-twelve-factor/)

  You must know:
  - What the Codebase factor is, and why a deployment should be a commit of the
    codebase rather than an uploaded copy.
  - What the Config factor is: what counts as configuration, why it is stored in
    the environment rather than in the code, and why a secret has no default
    value in the code.

  You do not need to know:
  - The other factors.
  - The factors' numbers.

- [Unix environment variables](https://archidep.ch/course/503-environment-variables/)

  You must know:
  - What environment variables are and why they are useful.

  You do not need to know:
  - The commands to read, list, set or remove environment variables
    (`echo $NAME`, `env`, `printenv`, `export`, `unset`), or how to set them in
    the shell configuration file.
  - How to read them from code.

- [Process management on Linux](https://archidep.ch/course/505-linux-process-management/)

  You must know:
  - What process management involves: starting processes in the order their
    dependencies require, stopping and restarting them, and restarting them when
    they crash.
  - What a process manager is and that operating systems usually have one
    built in.
  - That the init process is the process manager of the whole system, and that
    on Ubuntu it is systemd.
  - Why an application started by hand in an SSH session stops when the session
    closes, and does not come back after a crash or a reboot.
  - What a Unix signal is, who delivers it, and what a signal handler and the
    default handler are.
  - What the `kill` command does.
  - That a program can handle any signal except `SIGKILL`, and why `SIGKILL` is
    a last resort.
  - That systemd uses unit files, and what a unit file describes in principle:
    the command to run, as which user, in which directory, with which
    environment variables, after which other services, whether to restart it,
    and whether to start it at boot.
  - That you can use systemd to control processes (start them, stop them,
    restart them, etc).
  - That a service has no terminal, and that its standard output and standard
    error go to systemd's logs (the journal).
  - That systemd runs as root and can give a service its configuration from a
    file that the service's own user cannot read.

  You do not need to know:
  - The list of process managers or lightweight process managers.
  - Which signal is sent when, what each signal means, or the signals' numbers.
  - How to write a signal handler.
  - The syntax of unit files, the names of their options, or their location.
  - The syntax of systemd commands (`systemctl` and `journalctl`).

- [Domain Name System (DNS)](https://archidep.ch/course/507-dns/)

  You must know:
  - What the Domain Name System (DNS) is.
  - That the DNS is a hierarchy of names, whose parts are delegated from one
    manager to another, and what a DNS zone is.
  - What a DNS zone file and a resource record are in principle.
  - What an `A` record maps, and that a browser looks up the address of a name
    before it connects to it.
  - What a wildcard record is.

  You do not need to know:
  - The syntax of DNS zone files and records.
  - Record types other than `A`.
  - The names of the levels of the hierarchy, or who manages them.
  - How a name is resolved, the time to live (TTL) of a record, or how answers
    are cached.
  - How to buy a domain name or manage DNS on Gandi.net.
  - The commands used to check DNS resolution (`dig`, `ping`).

- [Reverse proxying](https://archidep.ch/course/509-reverse-proxy/)

  You must know:
  - What a reverse proxy is.
  - The main uses of a reverse proxy (sharing a port between several sites,
    hiding internal architecture or multi-component websites, TLS termination
    and load balancing).
  - That a reverse proxy can forward requests to different applications
    according to their path, so that several components appear as one website.
  - What vertical and horizontal scaling are.
  - Why, under load, a request can take much longer than the work it needs (the
    queue).
  - That each instance of an application needs a port of its own, and that a
    load balancer spreads the requests among the instances.
  - That several names can have the same IP address, so that one server can
    serve several sites, and how a reverse proxy tells them apart.
  - That the browser connects to the reverse proxy, which connects to the
    application, and who the application sees as its client.
  - That the reverse proxy and the application are separate processes, and what
    happens when the application stops.
  - The difference between serving a static site and proxying requests to an
    application.
  - Why an application should not listen on port 80 itself, and that nginx can
    safely listen on it instead (not how).
  - That nginx is a web server and reverse proxy.
  - The purpose (not the syntax) of the following directives:
    - [`proxy_pass`](https://nginx.org/en/docs/http/ngx_http_proxy_module.html#proxy_pass)
    - [`root`](https://nginx.org/en/docs/http/ngx_http_core_module.html#root)
    - [`server_name`](https://nginx.org/en/docs/http/ngx_http_core_module.html#server_name)

  You do not need to know:
  - What tunneling proxies, gateways or forward proxies are.
  - Other uses of reverse proxies (e.g. caching or optimization).
  - The paths to nginx configuration files or their syntax and directives
    (except the purpose of those mentioned above).
  - How to use the `sites-available` and `sites-enabled` directories.
  - The commands to check and reload nginx's configuration, or the difference
    between reloading and restarting it.
  - Which configuration nginx uses for a name none of them has (the default
    server).
  - The HTTP status codes nginx answers with when the application fails, or
    nginx's logs.
  - nginx's master and worker processes.
  - Apache, or the history and market share of nginx.
  - Origins, the same-origin policy and CORS.
  - How a load balancer chooses an instance, and when running more instances on
    one server helps.
  - Load testing, and Locust.
  - systemd unit templates and targets.
  - Java, Maven, or building an application before running it.

- [TLS/SSL certificates](https://archidep.ch/course/513-tls/)

  You must know:
  - What TLS protects against: someone reading or modifying the traffic, or
    pretending to be the server.
  - That HTTPS is HTTP through a TLS connection.
  - What a TLS certificate is and what it is used for.
  - That a TLS certificate contains the domain names it is valid for, the
    server's public key, and the signature of its issuer.
  - That a certificate is public, and is useless without the private key that
    goes with it, which is secret and never leaves the server.
  - Why a TLS certificate is considered valid or invalid.
  - What a self-signed TLS certificate is.
  - What a chain of trust is in the context of TLS certificates, and what root
    and intermediate certificates are.
  - What a trusted root certificate is.
  - What domain validation is, and at least one method of domain validation.
  - That certificates expire, and why their renewal should be automated.
  - What Let's Encrypt and Certbot are in principle.
  - Where TLS ends when nginx is a reverse proxy, and why the application does
    not need to change to be served over HTTPS.

  You do not need to know:
  - How the secure connection is negotiated (e.g. cipher suites, Diffie-Hellman
    key exchange, symmetric encryption).
  - The history and versions of SSL and TLS.
  - Wildcard certificates.
  - The commands to generate or inspect TLS certificates.
  - How to configure nginx to use one, or to redirect HTTP to HTTPS.
  - About purchasing TLS certificates, or Extended Validation.
  - How a certificate authority becomes trusted (root programs, the CA/Browser
    Forum).
  - The maximum lifetimes of certificates.
  - Certificate Transparency or the ACME protocol.
  - Where Certbot saves certificates, or how it renews them.

### Automated Deployment

- [Git hooks](https://archidep.ch/course/601-git-hooks/)

  You must know:
  - What a Git hook is.
  - When the `post-receive` hook is executed.
  - Where a hook runs: client-side and server-side hooks, and where the output
    of a server-side hook appears.
  - That hooks are not cloned, and why.
  - That a server can be a Git remote reached over SSH, and that each remote
    only has what was pushed to it.
  - That a server-side hook runs as the user who pushed.
  - That a push changes files, not running processes, unless you add a hook to
    do it.
  - The two ways of deploying with a push: pushing to the server, with a
    `post-receive` hook, and pushing to GitHub, with a webhook, and how they
    differ.
  - What a webhook is, and that it is not a Git hook.

  You do not need to know:
  - The list of Git hooks.
  - How to create a Git hook.

### Docker Deployment

- [Docker](https://archidep.ch/course/701-docker/)

  You must know:
  - The difference between a virtual machine and a container.
  - That a container is one or more processes of the host, run by its kernel,
    with their own view of the files, the network and the processes.
  - What a Docker image and a Docker container are, and how they relate.
  - The parts of the Docker workflow: the client, the daemon and the registry.
  - That a container runs as long as the process of its command.
  - That an image is made of read-only layers, and that each container adds a
    writable layer of its own.
  - The difference between building an image and running a container.
  - Why the application in a container must not run as `root`.
  - What a Dockerfile is and the purpose (not the syntax) of the following
    instructions:
    - [`CMD`](https://docs.docker.com/engine/reference/builder/#cmd)
    - [`COPY`](https://docs.docker.com/engine/reference/builder/#copy)
    - [`FROM`](https://docs.docker.com/engine/reference/builder/#from)
    - [`RUN`](https://docs.docker.com/engine/reference/builder/#run)
    - [`USER`](https://docs.docker.com/engine/reference/builder/#user)
    - [`WORKDIR`](https://docs.docker.com/engine/reference/builder/#workdir)

  You do not need to know:
  - Other Dockerfile instructions.
  - Private Docker image registries.
  - `docker commit`, the union file system and copy-on-write.
  - Image sizes on disk.
  - The build cache.
  - The `docker` commands and their options.

- [Docker Isolation](https://archidep.ch/course/703-docker-isolation/)

  You must know:
  - That each container has its own network, with its own IP address, ports and
    `localhost`, and that nothing outside Docker can reach it unless a port is
    published.
  - That a published port is a port of the host, while the container's port can
    be another.
  - That Docker containers are in the same default Docker network unless you
    specify otherwise.
  - That you can create other Docker networks yourself to further isolate
    containers from each other, and that on a network you create, containers
    reach each other by name.
  - That data stored inside a Docker container is kept when the container is
    stopped, and lost when it is removed.
  - That Docker container data can be persisted outside of the container using
    bind mounts (on the host) or Docker volumes (managed by Docker).

  You do not need to know:
  - The list of default Docker networks (bridge, host, none).
  - The technical details of how Docker network isolation works and the commands
    to manage Docker networks.
  - The commands or options to manage Docker bind mounts and volumes.

- [Docker Compose](https://archidep.ch/course/705-docker-compose/)

  You must know:
  - Why each container should have only one job.
  - What is the purpose of Docker Compose.
  - What a Compose file is in principle.
    - What is a Compose service and how it relates to Docker containers.
    - The purpose (not the syntax) of the following Compose file service keys:
      - [`build`](https://docs.docker.com/compose/compose-file/05-services/#build)
      - [`depends_on`](https://docs.docker.com/compose/compose-file/05-services/#depends_on)
      - [`environment`](https://docs.docker.com/compose/compose-file/05-services/#environment)
      - [`image`](https://docs.docker.com/compose/compose-file/05-services/#image)
      - [`ports`](https://docs.docker.com/compose/compose-file/05-services/#ports)
      - [`restart`](https://docs.docker.com/compose/compose-file/05-services/#restart)
      - [`volumes`](https://docs.docker.com/compose/compose-file/05-services/#volumes)
  - What you can do with the Docker Compose commands (manage services).
  - That Compose creates a network for the application, in which services reach
    each other by the name of their service, and that only what must be reached
    from outside publishes a port.
  - That containers are ephemeral: code goes in the image, configuration is
    given to the container (never in the image or the repository), and data goes
    in a volume.
  - That the Docker daemon runs containers in the background and starts them
    again, as systemd does for services, and that systemd runs the daemon.
  - That a server only needs Docker to run a containerized application.

  You do not need to know:
  - The syntax of Docker Compose commands and options.
  - The syntax of Compose files.
  - Running several instances of a service, or several networks, with Compose.
  - How the PostgreSQL image initializes its database.

### Managed Deployment

- [Platform-as-a-Service (PaaS)](https://archidep.ch/course/801-paas/)

  You must know:
  - How a PaaS platform works in principle: its build system builds and deploys
    your code, it runs your application in containers, it provides the database
    and the reverse proxy, and it keeps the system up to date.
  - That a platform relies on the conventions of your language or framework.
  - That you deploy by pushing, either to a Git remote on the platform, or to
    GitHub, which notifies the platform with a webhook.
  - That you configure an application on a platform with environment variables.
  - What a platform does for you that you did yourself on your server.
  - The difference between hosting a static site and running an application
    with a database on a platform.

  You do not need to know:
  - How to sign up, the configuration steps, or the platforms' command line
    tools.
  - The limits and prices of free plans.

## Exercises

The exercises of this course illustrate the theoretical concepts. You should
understand the concepts behind what you did during the exercises, but you do not
need to remember the exact commands used.

You must know how to deploy a web application on a cloud platform with the
Infrastructure-as-a-Service (IaaS) service model, which you put in practice
during the following exercises:

- [Deploy a web application with SFTP](https://archidep.ch/course/410-sftp-deployment/)
  [:classical_building: (architecture)](https://archidep.ch/course/410-sftp-deployment/#classical_building-architecture)
- [Deploy a web application with Git](https://archidep.ch/course/501-git-clone-deployment/)
  [:classical_building: (architecture)](https://archidep.ch/course/501-git-clone-deployment/#classical_building-architecture)
- [Configure a web application through environment variables](https://archidep.ch/course/504-config-through-environment/)
  [:classical_building: (architecture)](https://archidep.ch/course/504-config-through-environment/#classical_building-architecture)
- [Manage a web application with systemd as a Process Manager](https://archidep.ch/course/506-systemd-deployment/)
  [:classical_building: (architecture)](https://archidep.ch/course/506-systemd-deployment/#classical_building-architecture)
- [Domain name configuration](https://archidep.ch/course/508-dns-config/)
  [:classical_building: (architecture)](https://archidep.ch/course/508-dns-config/#classical_building-architecture)
- [Deploy a web application with nginx as a reverse proxy](https://archidep.ch/course/511-nginx-reverse-proxy-deployment/)
  [:classical_building: (architecture)](https://archidep.ch/course/511-nginx-reverse-proxy-deployment/#classical_building-architecture)

You must understand how to use a reverse proxy to deploy several web sites or
applications on the same server and use other features such as TLS termination,
hiding multiple components or scaling, which you put in practice during the
following exercises:

- [Deploy a static site with nginx](https://archidep.ch/course/510-nginx-static-deployment/)
  [:classical_building: (architecture)](https://archidep.ch/course/510-nginx-static-deployment/#classical_building-architecture)
- [Deploy a web application with nginx as a reverse proxy](https://archidep.ch/course/511-nginx-reverse-proxy-deployment/)
  [:classical_building: (architecture)](https://archidep.ch/course/511-nginx-reverse-proxy-deployment/#classical_building-architecture)
- [Horizontally scale a web application with nginx as a load balancer](https://archidep.ch/course/512-brewscale-deployment/)
  [:classical_building: (architecture)](https://archidep.ch/course/512-brewscale-deployment/#classical_building-architecture)
- [Provision a TLS certificate with Certbot and Let's Encrypt](https://archidep.ch/course/514-certbot-deployment/)
  [:classical_building: (architecture)](https://archidep.ch/course/514-certbot-deployment/#classical_building-architecture)
- [Deploy a multi-component web application with nginx](https://archidep.ch/course/515-revprod-deployment/)
  [:classical_building: (architecture)](https://archidep.ch/course/515-revprod-deployment/#classical_building-architecture)
- [Deploy Minesweeper, a Phoenix (Elixir) web application with a PostgreSQL database][graded]
  [:classical_building: (architecture)][graded-architecture]

You must understand how to set up automated deployments with Git hooks, which
you put in practice during the following exercises:

- [Set up an automated deployment with Git hooks](https://archidep.ch/course/602-git-automated-deployment/)
  [:classical_building: (architecture)](https://archidep.ch/course/602-git-automated-deployment/#classical_building-architecture)
- [Deploy Minesweeper, a Phoenix (Elixir) web application with a PostgreSQL database][graded]
  [:classical_building: (architecture)][graded-architecture]

You must understand how to containerize various applications with Docker and
define a portable, easily deployable architecture with Docker Compose, which
you put in practice during the following exercises:

- [Containerize a web application using Docker](https://archidep.ch/course/702-docker-brewscale/)
  [:classical_building: (local architecture)](https://archidep.ch/course/702-docker-brewscale/#classical_building-local-architecture)
  [:classical_building: (server architecture)](https://archidep.ch/course/702-docker-brewscale/#classical_building-server-architecture)
- [Explore container isolation](https://archidep.ch/course/704-container-isolation/)
- [Deploy a web application with Docker Compose](https://archidep.ch/course/706-docker-compose-deployment/)
  [:classical_building: (architecture)](https://archidep.ch/course/706-docker-compose-deployment/#classical_building-architecture)

You must understand how to deploy various applications to a cloud platform with
the Platform-as-a-Service (PaaS) service model, which you put in practice during
the following exercises:

- [Deploy static sites to GitHub Pages](https://archidep.ch/course/802-github-pages-deployment/)
- [Deploy static sites to Netlify](https://archidep.ch/course/803-netlify-static-deployment/)
- [Deploy web applications with a database to Render](https://archidep.ch/course/804-render-deployment/)

## Architecture

You must be capable of drawing a simple architecture diagram representing the
main processes involved in the deployments you have performed during the course
without Docker, and how they communicate or affect each other. Such a diagram
should contain:

- The processes directly responsible for running and exposing the deployed
  application or website (e.g. the application, the reverse proxy), once the
  deployment is complete.
- Processes that manage other processes (e.g. systemd).
- Communication between processes (e.g. the application accesses the database),
  and communication between processes and the outside world (e.g. a browser
  makes a request on a port which is handled by a specific process).

  > You do not need to know port numbers by heart except the two standard
  > HTTP(S) ports. Other port numbers will be provided.

- Control relationships between processes (e.g. systemd manages the
  application).

You do not need to represent:

- Short-lived processes (e.g. short-lived commands executed to set up the
  deployment).
- Processes related to accessing your server (e.g. your terminal, SSH- and
  Git-related processes).
- The commands used to run each process.
- The configuration files involved.
- How to draw Docker containers or Docker networks.

When drawing processes, you can simplify by assuming that each program runs only
one process when executed, as the course's diagrams do.

You will find examples in the exercises' architecture diagrams mentioned above.

[graded]: https://archidep.ch/course/603-graded-deployment/
[graded-architecture]: https://archidep.ch/course/603-graded-deployment/#classical_building-architecture
