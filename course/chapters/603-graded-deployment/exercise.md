---
title: Deploy Minesweeper, a Phoenix (Elixir) web application with a PostgreSQL database
cloud_server: details
excerpt_separator: <!-- more -->
graded: true
---

The goal of this exercise is to put in practice the knowledge acquired during
previous exercises to deploy a new application from scratch on your server. The
application you must deploy is a small web game, a [minesweeper][minesweeper].
Its code is [available on GitHub][repo].

It has two parts:

- The backend is an [Elixir][elixir] web application, built with the
  [Phoenix][phoenix] web framework. It renders the home page in HTML, and
  provides a [JSON][json] [API][api] to start games and play moves. It stores
  the games in a [PostgreSQL][postgres] database.
- The frontend is the code of the page, written in [Elm][elm] and compiled to
  JavaScript. It runs in the browser, and makes [AJAX requests][ajax] to the
  backend's API as you play.

You do not need to know the specifics of these technologies. Your goal is only
to deploy the application as indicated by the instructions. You will not need to
modify it except for a very small change at the end to test your automated
deployment.

You must deploy the provided application in the same way as Guess It in
previous exercises:

- Install the language necessary to build the application, which is different
  from Guess It's.
- Clone your fork of the application into a deployment directory in `/srv`.
- Run the application as a systemd service, as a dedicated user, with its
  configuration in a file in `/etc`.
- Serve the application through nginx acting as a reverse proxy.
- Provision a TLS certificate for the application and configure nginx to use it.
- Set up an automated deployment via a Git hook for this application.

Your deployment **MUST** meet the following requirements:

- The application **MUST** be reachable at `https://minesweeper.jde.archidepN.ch`
  (replacing `jde` with your username and `archidepN.ch` with your class's
  domain).
- The application **MUST** run in production mode, as a Mix release (see its
  documentation).
- The application **MUST** be run by systemd, which **MUST** start it
  automatically when your server boots, and restart it if it crashes.
- The application **MUST** run as a dedicated system user named `minesweeper`,
  not as your own user (e.g. `jde`). This user **MUST NOT** be able to log in,
  and **MUST NOT** be allowed to use `sudo`.
- The deployment **MUST** be a clone of your fork of the repository in
  `/srv/minesweeper`, owned by your own user. The `minesweeper` user **MUST** be
  able to read it, but **MUST NOT** be able to modify it.
- The configuration of the application **MUST** be in the
  `/etc/minesweeper/minesweeper.env` file, which only `root` can read, and which
  systemd reads to give the application its environment variables. It **MUST
  NOT** be in the code: `git status` in `/srv/minesweeper` **MUST** show no
  changes, and you **MUST NOT** use the application's `config/local.exs`
  configuration file.
- The application **MUST** be accessible **only through nginx**. It **MUST NOT**
  be exposed directly on a publicly accessible port. In the cloud servers used
  in this course, ports 3000 and 3001 are open for testing. **DO NOT** use these
  ports in the final setup.
- Clients accessing the application over HTTP **MUST** be redirected to HTTPS.
- Pushing a new commit to your server **MUST** deploy it: a Git hook **MUST**
  update the dependencies, build the new version of the application, and
  restart it.

<!-- more -->

## :exclamation: Getting started

{% callout type: exercise %}

The [project's README][readme] explains how to set up and run the application.
That README is generic: it is not written specifically for this course or this
exercise.

The instructions on **this page** explain what you must do, and remind you how
you did it for Guess It.

The instructions in the project's README will be useful to you at various
points, but be careful not to blindly copy-paste and execute commands from it
without understanding what you are doing in the context of the exercise.

{% endcallout %}

{% callout type: more, id: minesweeper-technologies %}

What are Elixir, Erlang, Phoenix and Elm? Minesweeper uses the following
technologies:

- The backend is written in [Elixir][elixir], a programming language designed
  for building scalable and maintainable applications.
  - Elixir runs on the [Erlang][erlang] virtual machine, known as the BEAM,
    which was created to run telephone switches that must never stop. Elixir
    code is compiled to bytecode that this virtual machine runs, much like Java
    code is compiled to bytecode for the Java Virtual Machine.
  - [Phoenix][phoenix] is a web framework written in Elixir, much like
    [Express][express] is a web framework for Node.js, or [Laravel][laravel] for
    PHP.
- The frontend is written in [Elm][elm], a functional language for web frontends
  whose compiler catches most mistakes before the code ever runs, and explains
  them in famously helpful error messages. Browsers do not run Elm: its compiler
  translates it to JavaScript, which they do run. npm installs that compiler
  with the frontend's other dependencies.
- [PostgreSQL][postgres] is a powerful, open source object-relational database
  system, the same one Guess It uses.

{% endcallout %}

### :exclamation: Fork the repository

You must [fork][fork] the [application's repository][repo] to your own GitHub
account, because this exercise requires that you make changes to the application
later, after setting up the automated deployment with a Git hook.

{% note type: warning %}

On your computer, use your **own** repository's **SSH** clone URL. This way you
will have push access to your repository.

On your server, use your **own** repository's **HTTPS** clone URL, as in the
[Git clone exercise][git-clone-exercise]. Since the repository is public, you
will be able to clone it without authentication. You will not need push access
on your server.

{% endnote %}

### :exclamation: Install the requirements

{% callout type: exercise %}

Connect to your cloud server with SSH for this part.

{% endcallout %}

The [project's README][readme] lists the requirements of the application. You
already have two of them on your server:

- **PostgreSQL**, which you installed in the [SFTP exercise][sftp-postgresql] for
  Guess It. Minesweeper will have a database of its own on the same PostgreSQL
  server.
- **Node.js**, which you also installed in the [SFTP exercise][sftp-nodejs]. It
  is only used to build Minesweeper's frontend: unlike Guess It, Minesweeper
  does not run with Node.js.

Check that their versions are compatible with the README's requirements:

```bash
$> psql --version
$> node --version
```

You must install **Erlang and Elixir** yourself. The version of Elixir that
Ubuntu provides is not the same on every version of Ubuntu, and may be too old,
so use the [installation script][elixir-install] provided by the Elixir project
instead. Download it, then run it with the versions of Elixir and Erlang/OTP to
install:

```bash
$> cd ~

$> curl -fsSO https://elixir-lang.org/install.sh

$> sh install.sh elixir@1.20.5 otp@29.1.3
...
checking OTP... 29 ok
checking Elixir... 1.20.5 ok

Run this (or add to your ~/.bashrc or similar file):

    export PATH=$HOME/.elixir-install/installs/otp/29.1.3/bin:$PATH
    export PATH=$HOME/.elixir-install/installs/elixir/1.20.5-otp-29/bin:$PATH
```

{% note type: tip %}

`curl -fsSO` saves the script in a file named after the URL, `install.sh`,
instead of printing it. You can read it with `less install.sh` before running
it, which is a good habit with any script downloaded from the Internet.

{% endnote %}

The script installed Erlang and Elixir in a directory of your home,
`~/.elixir-install`, without `sudo`. Your shell does not know about them yet:
the [`PATH` environment variable][path] lists the directories where it looks for
commands, and does not include theirs. Add the two lines the script printed to
the end of your `~/.bashrc` file, which your shell reads when it starts:

```bash
$> echo 'export PATH=$HOME/.elixir-install/installs/otp/29.1.3/bin:$PATH' >> ~/.bashrc

$> echo 'export PATH=$HOME/.elixir-install/installs/elixir/1.20.5-otp-29/bin:$PATH' >> ~/.bashrc
```

{% note type: warning %}

Use single quotes, as above, so that `$HOME` and `$PATH` are written in the file
as they are, rather than replaced by their current values. Use `>>`, which adds
to the end of the file, and not `>`, which would replace the whole file.

{% endnote %}

Close your SSH connection and connect again, so that your shell reads
`~/.bashrc` with the new lines.

#### :question: Optional: check that everything has been correctly installed

You can check that **Erlang and Elixir have been correctly installed** by
displaying the version of the `elixir` command:

```bash
$> elixir --version
Erlang/OTP 29 [erts-17.1.2] [source] [64-bit] ... [jit]

Elixir 1.20.5 (compiled with Erlang/OTP 29)
```

You can also check that Elixir is working correctly by running the following
command:

```bash
$> elixir -e 'IO.puts(1 + 2)'
3
```

{% callout type: more, id: minesweeper-elixir-install %}

The installation script downloaded Erlang and Elixir already compiled, so it did
not need to build them from source. It installed them for your user only: the
other users of your server, including the `minesweeper` user you will create
later, cannot get into your home directory to use them.

That is not a problem. Elixir is needed to **build** Minesweeper, which you will
do as yourself, by hand and later in your Git hook. Once built, a Mix release of
the application contains a copy of the Erlang virtual machine, and runs without
Elixir being installed at all.

{% endcallout %}

### :exclamation: Create the deployment directory

Create the `/srv/minesweeper` directory and give it to yourself, as you did for
Guess It in the [Git clone exercise][git-clone-directory]. Then clone your fork
into it.

{% note type: warning %}

Since you will need to commit and push changes later, **DO NOT** use the
`https://github.com/ArchiDep/minesweeper.git` URL to clone the repository as
suggested in the README. That repository belongs to the course. **Use your own
fork's HTTPS clone URL**.

Do not run `git clone`, `mix` or `npm` with `sudo` in this exercise. The files
they create would belong to `root`.

{% endnote %}

### :exclamation: Perform the initial setup

You must perform the **initial setup** instructions indicated in the [project's
README][readme], in `/srv/minesweeper`.

{% note type: tip %}

When you reach the step where you need to "Configure the application", you will
see that Minesweeper has two configuration mechanisms: environment variables or
a local configuration file. **Use environment variables.** The requirements of
this exercise forbid the local configuration file, `config/local.exs`.

You will write the variables in a configuration file for systemd later, as you
did for Guess It. The `export` sample commands provided in the README are only
examples, and only set the variables in the shell and SSH session where you run
them.

{% endnote %}

{% note type: tip %}

The commands of the following sections that need the configuration, such as
those that run the tests or the application, need the environment variables in
front of them, as you did with Guess It in the [configuration
exercise][config-run]. Minesweeper checks its whole configuration before running
any of them, so they need both the database connection URL and the secret key
base, even when they use only one of the two. For example:

```bash
$> MINESWEEPER_DATABASE_URL='ecto://minesweeper:********@localhost:5432/minesweeper' \
   MINESWEEPER_SECRET_KEY_BASE='********' \
   MINESWEEPER_HTTP_PORT=3001 \
   mix phx.server
```

Generate a secret key base by running `mix phx.gen.secret` in
`/srv/minesweeper`, after compiling the application. Do not reuse the example of
the README. Keep it: you will put it in the configuration file later.

{% endnote %}

{% callout type: more, id: minesweeper-setup %}

What did these commands do? Read this section if you want to understand what you
have done so far.

**:books: The PostgreSQL `createuser` and `createdb` commands**

The setup instructions use the `createuser` and `createdb` commands. These
commands come with the PostgreSQL server and can be used to manage PostgreSQL
users and databases on the command line:

- The **`createuser --interactive --pwprompt minesweeper` command** creates a
  PostgreSQL user named "minesweeper" and asks you to define a password for that
  user. The application will use this PostgreSQL username and password to
  connect to the database.
- The **`createdb --owner minesweeper minesweeper` command** creates an empty
  PostgreSQL database named "minesweeper" and owned by the "minesweeper" user.
  This is the database that the application will use.

They do the same as the `CREATE USER` and `CREATE DATABASE` queries of Guess
It's `schema.sql`, which you ran in the [SFTP exercise][sftp-exercise].

The commands are prefixed with `sudo -u postgres` to run them as the `postgres`
Unix user, which was created when you installed PostgreSQL, and which has
administrative privileges on the entire PostgreSQL server.

**:books: The `mix` command**

[Mix][mix] is the build tool of Elixir, much like [npm][npm] for Node.js:

- **`mix deps.get`** downloads the application's dependencies, the Elixir
  libraries it requires to work, like the Phoenix web framework. They are
  downloaded from [Hex][hex], the package registry of the Elixir ecosystem, and
  saved in the `deps` directory, as npm saves them in `node_modules`.
- **`mix compile`** compiles the Elixir source code into bytecode for the Erlang
  virtual machine, in the `_build` directory.

The `deps`, `_build` and `priv/static` directories are listed in the project's
`.gitignore` file, like `node_modules` for Guess It: they are not committed, and
`git status` does not show them.

{% endcallout %}

### :question: Optional: run the automated tests

Minesweeper includes an automated test suite. [Automated tests][automated-tests]
are programs that check that the application works by simulating input and
checking output. The [project's README][readme] explains how to set up and run
them.

Running these tests is entirely optional, but it will make sure that everything
is working properly, including that the application can connect to and migrate
its database.

Run the tests against the separate `minesweeper-test` database the README has
you create, not the `minesweeper` database: **the database connection URL must
end with `/minesweeper-test`**. For example:

```bash
$> MINESWEEPER_DATABASE_URL='ecto://minesweeper:********@localhost:5432/minesweeper-test' \
   MINESWEEPER_SECRET_KEY_BASE='********' \
   MIX_ENV=test mix test
```

{% note type: more %}

If you are curious, the source code for these tests is in [the `test`
directory][tests-source].

{% endnote %}

### :question: Optional: run the application in development mode

Before running the application in production mode and setting up the systemd
service, nginx configuration and automated deployment, you can run the
application in development mode by hand to make sure it works. The [project's
README][readme] explains how to do this.

Run it on port `3001` for this simple test, as that is one of the ports that are
open in your server's firewall. Then visit `http://W.X.Y.Z:3001` to check that
the application works (replacing `W.X.Y.Z` with your server's IP address). Stop
it by typing `Ctrl-C` twice once you are done.

{% note type: more %}

The README has you run `mix ecto.migrate` first. It runs the application's
[database migrations][migrations]: scripts that create the tables the
application needs in its database, and that change them when a new version
needs it. In development mode, you run them yourself. The release you will build
next runs them by itself each time it starts.

{% endnote %}

This is a simplified architecture of the running processes and communication
flow when you are running Minesweeper in development mode:

![Placeholder for the development architecture diagram](images/development-architecture-placeholder.svg)

{% note type: warning %}

This is **NOT** the final architecture of this exercise. This is a temporary
development version that you can launch by hand to make sure that Minesweeper
works correctly. At this stage, systemd and nginx do not run it yet.

{% endnote %}

### :exclamation: Run the application in production mode

Follow the instructions in the [project's README][readme] to build the
application in production mode, and assemble a Mix release.

You can run the release by hand on port `3001` to check that it works, as you
did in development mode, before you have systemd run it.

{% callout type: more, id: minesweeper-production-mode %}

A **Mix release** is a self-contained directory, in
`_build/prod/rel/minesweeper`, which holds the compiled application, all its
dependencies, and a copy of the Erlang virtual machine. You could copy that
directory to another server with the same operating system and run it there,
without installing Erlang or Elixir. The `bin/minesweeper` script in it starts
the application.

This is a difference with Guess It. Node.js reads Guess It's JavaScript code
each time the application starts, so the code you deploy is the code that runs.
Minesweeper's code is compiled beforehand: changing a source file changes
nothing until you build a new release.

The frontend build compiles the frontend's Elm code to JavaScript and bundles
it in production mode, and `mix phx.digest` then compresses and digests the
result. To "digest" a web asset is to include a hash of its contents in the file
name [for the purposes of caching][http-caching]. You can list the
`priv/static/js` directory to see the digested assets. When a file's content
changes, its hash changes, and so does its name. Browsers can therefore keep an
asset in their cache indefinitely: a new version always has a new name.

{% endcallout %}

## :exclamation: Create a dedicated user

Create a system user named `minesweeper` to run the application, and give it
read access to `/srv/minesweeper`, as you did for Guess It in the [systemd
exercise][systemd-user]: the directory must belong to the `minesweeper` group,
with the permissions `750`, and the files inside must stay yours.

{% note %}

As with Guess It, the same name is used for several things that belong to the
same application: the `minesweeper` Unix user that runs the application, the
`minesweeper` PostgreSQL user it connects to the database as, the `minesweeper`
database, the `/srv/minesweeper` and `/etc/minesweeper` directories, and the
`minesweeper` service.

{% endnote %}

## :exclamation: Put the configuration in a file

Create the `/etc/minesweeper/minesweeper.env` file, readable and writable only by
`root`, as you did for Guess It in the [systemd exercise][systemd-config]. Put
in it the variables described in the configuration section of the [project's
README][readme-configuration], with the values of your deployment. You may leave
out the limits on the number and duration of games, whose default values are
fine.

{% note type: tip %}

The `MINESWEEPER_URL` variable is the address at which the application is
publicly available: the address of your nginx site, with `https://`.

Use the secret key base you generated during the initial setup.

{% endnote %}

{% note type: tip %}

You may use the publicly accessible port 3001 temporarily for testing, but you
must use another free port that is not exposed to complete the exercise, since
one of the requirements is to expose the application only through nginx. Port
3000 is already used by Guess It.

{% endnote %}

## :exclamation: Create a systemd service

Create and enable a systemd unit file like in the [systemd
exercise][systemd-exercise]. Make the necessary changes to run Minesweeper
instead of Guess It.

{% note type: tip %}

You will find the command to run the release in [the project's README][readme].
Remember that systemd requires the absolute path of the program in `ExecStart`.

{% endnote %}

Once you have enabled and started the service, it should start automatically the
next time you restart the server with `sudo reboot`.

## :exclamation: Serve the application through nginx

Create an nginx configuration to serve the application at
`minesweeper.jde.archidepN.ch`, like in the [reverse proxy
exercise][reverse-proxy-exercise]. Its `proxy_pass` directive must forward
requests to the port you configured for Minesweeper.

{% note type: more %}

Minesweeper serves its own static files (the compiled frontend, its stylesheets
and images) from its `priv/static` directory, so a single `location /` that
proxies everything to the application is enough, as for Guess It.

{% endnote %}

## :exclamation: Provision a TLS certificate

Obtain a TLS certificate valid for `minesweeper.jde.archidepN.ch`, and configure
nginx to use it, like in the [TLS exercise][certbot-exercise].

{% callout type: warning %}

Your certificate from the TLS exercise is not valid for the new name. Run
`sudo certbot --nginx` **once**, and select **all** your sites, including
Minesweeper. Certbot tells you that you have an existing certificate with some of
these names, and asks whether to expand it: answer `E` to replace it with a
certificate valid for all of them.

Let's Encrypt limits how many certificates the same domain may get per week, and
your whole class shares the same domain. Make sure Minesweeper works at
`http://minesweeper.jde.archidepN.ch` before you run Certbot, and do not run it
again to experiment.

{% endcallout %}

## :exclamation: Set up an automated deployment with a Git hook

Change your deployment so that the application can be automatically updated via
a Git hook, like in the [automated deployment exercise][automated-exercise]:
configure the repository in `/srv/minesweeper` to accept pushes, and write a
`post-receive` hook.

Compared to Guess It, the hook must perform additional steps for the automated
deployment to work correctly:

- The backend and frontend dependencies must be updated, in case there are new
  or upgraded ones.
- The frontend must be rebuilt, in case its source files have changed.
- A new release must be assembled, in case the backend's source files have
  changed.
- The systemd service must be restarted, so that the new release runs.

The [project's README][readme-updating] explains how to do all of this except
restarting the systemd service, which you can do with `sudo systemctl restart
minesweeper`, as for Guess It.

{% note type: tip %}

Your hook runs as you, but not in a shell you are logged into. Ubuntu's
`~/.bashrc` stops early when the shell is not interactive, so the lines you
added there to find `mix` do not apply to your hook. Your hook must set the
`PATH` variable itself, with the same `export` lines, before it runs `mix`.

{% endnote %}

### :exclamation: Test the automated deployment

{% callout type: exercise %}

Do this part of the exercise on your computer, not on your server.

{% endcallout %}

Clone your fork of the repository on your computer, add a remote pointing to
your server, then commit and push a change to test the automated deployment.

Here's some visible changes you could easily make:

- Change the title in the page's header, in the
  `lib/minesweeper_web/layout/app.html.eex` file.
- Change the names of the difficulty levels, such as "Beginner", in the
  frontend's `assets/elm/Main.elm` file.

## :exclamation: Delivery instructions

Send an email to Simon Oulevay with the URL to your deployed application (e.g.
`https://minesweeper.jde.archidepN.ch`), no later than Wednesday, December 9th
2026 at 23:59.

## :checkered_flag: What have I done?

You have deployed a new application to your server from scratch, in a language
you had never deployed before, using the knowledge you acquired during the
previous deployment exercises.

Most of the deployment did not depend on the language. systemd runs a release
of Minesweeper as it ran Guess It's `node` process, as a user of its own with its
configuration from a file in `/etc`. nginx forwards requests to it as it did to
Guess It, and does not know what language answers them. Certbot and Git did the
same work for both applications.

What changed is how the application gets from its source code to a running
process. Guess It's code runs as it is. Minesweeper's must be built first, as
[Brewscale's][brewscale-build] was: Mix compiles its Elixir code into bytecode
for the Erlang virtual machine, as Maven compiled Brewscale's Java code into
bytecode for the JVM, and the build also bundles its frontend. The release is
what Brewscale did not have: Brewscale's jar needed Java installed on the
server to run, while Minesweeper's release brings its own copy of the Erlang
virtual machine. The tools to build it, Erlang and Elixir, are only needed
where it is built.

Your hook now does that build on every push. Like any deployment step done by a
program rather than by you, it runs without your shell's configuration, so
everything it needs must be written in the hook itself.

### :classical_building: Architecture

This is a simplified architecture of the main running processes and
communication flow at the end of this exercise:

{% include diagrams/603-minesweeper.html %}

## :file_folder: Where is everything?

These are the files and directories of your server that matter for this
deployment.

<div class="file-map">

| Path                                                                                      | What it is                                                                                        | What you did                                                                         | Who uses it                                                                    |
| :---------------------------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------ | :----------------------------------------------------------------------------------- | :----------------------------------------------------------------------------- |
| :file_folder: `~/.elixir-install` <span class="new">new</span>                            | Erlang and Elixir, installed for your user only                                                   | Installed them with the installation script                                          | You and your hook, to build Minesweeper                                        |
| :page_facing_up: `~/.bashrc` <span class="changed">changed</span>                         | The commands your shell runs when it starts                                                       | Added the directories of Erlang and Elixir to `PATH`                                 | Your shell, when you connect. Not your hook                                    |
| :file_folder: `/srv/minesweeper` <span class="new">new</span>                             | Your deployment: a clone of your fork, which also receives your pushes                            | Created it, cloned your fork into it, and gave it to the `minesweeper` group         | You, to build and deploy. The `minesweeper` user reads it                      |
| :file_folder: `/srv/minesweeper/_build/prod/rel/minesweeper` <span class="new">new</span> | The release: the compiled application, its dependencies, and a copy of the Erlang virtual machine | Built it with `mix`, by hand and then from your hook                                 | systemd runs it, as the `minesweeper` user                                     |
| :file_folder: `/srv/minesweeper/priv/static` <span class="new">new</span>                 | The frontend, bundled and digested                                                                | Built it, by hand and then from your hook                                            | Mix, which copies it into the release, from which Minesweeper serves it        |
| :page_facing_up: `/srv/minesweeper/.git/hooks/post-receive` <span class="new">new</span>  | The hook: how to build and restart Minesweeper after each push                                    | Wrote it, and made it executable                                                     | Git, which runs it as you after each push                                      |
| :page_facing_up: `/etc/minesweeper/minesweeper.env` <span class="new">new</span>          | The configuration, with the database password and the secret key base                             | Wrote it, readable by `root` only                                                    | systemd, as `root`. The application only gets the variables in its environment |
| :page_facing_up: `/etc/systemd/system/minesweeper.service` <span class="new">new</span>   | The unit file: how and when to run Minesweeper                                                    | Wrote it, and enabled it                                                             | systemd, to know how to run the application                                    |
| :page_facing_up: `/etc/passwd` <span class="changed">changed</span>                       | The list of the server's Unix users                                                               | Added the `minesweeper` user                                                         | systemd, to find the user that runs the application                            |
| :page_facing_up: `/etc/nginx/sites-available/minesweeper` <span class="new">new</span>    | The configuration of Minesweeper's site, on port 443 with the certificate                         | Wrote it, enabled it with a link in `sites-enabled`, and let Certbot add HTTPS to it | nginx, to forward the site's requests to Minesweeper                           |
| :file_folder: `/etc/letsencrypt/live/…` <span class="changed">changed</span>              | Your certificate, now also valid for Minesweeper's name                                           | Nothing: Certbot replaced it when you expanded it                                    | nginx's master process, which runs as `root`                                   |

</div>

You can explore all of this yourself: `ls -l` shows what a directory contains,
with its permissions, and `cat`, `head` and `tail` what a file contains, as in
the [command line cheatsheet][command-line-cheatsheet]. Use `sudo` for what only
`root` can read. For example:

```bash
# The release, with the program systemd runs in its bin directory.
$> ls -l /srv/minesweeper/_build/prod/rel/minesweeper

# The digested assets of the frontend.
$> ls /srv/minesweeper/priv/static/js
```

## :boom: Troubleshooting

Here's a few tips about some problems you may encounter during this exercise.
Note that some of these errors can happen in various situations:

- When running a command manually from your terminal.
- When systemd tries to start your service.
- When your `post-receive` Git hook executes.

### :boom: `elixir: command not found` or `mix: command not found`

Your shell cannot find Erlang and Elixir, which are installed in your home
directory:

- If you see this in your terminal, check that you have added the two `export`
  lines to the end of your `~/.bashrc` file, with `tail ~/.bashrc`, and that you
  have connected to your server again since.
- If you see this in the output of your Git hook, with `remote:` in front of it,
  your hook must set the `PATH` variable itself: see [Set up an automated
  deployment with a Git hook](#set-up-an-automated-deployment-with-a-git-hook).

### :boom: `Shall I install Hex?`

Mix needs [Hex][hex], the package manager of Elixir, to download the
dependencies, and asks whether to install it the first time you run `mix
deps.get`. Answer `Y`. Mix installs it in your home directory, once for all your
projects.

If your Git hook asks this question, it cannot answer it, and fails. Run `mix
local.hex --force` on your server, as yourself, then push again.

### :boom: Daemons using outdated libraries

APT may open a purple full-screen dialog to prompt you to restart some services.
See the [same problem in the SFTP exercise][sftp-outdated-daemons].

### :boom: `password authentication failed for user "minesweeper"`

The application or its automated tests cannot connect to the database:

- Did you properly create the `minesweeper` PostgreSQL user and database?
- Is the database connection URL correct, with the right password? Check the
  `MINESWEEPER_DATABASE_URL` variable, in your configuration file or in front of
  the command you are running.
- If you are running the automated tests, does the URL point to the
  `minesweeper-test` database?

### :boom: `Secret key base is not set`

Minesweeper checks its whole configuration before running any `mix` command that
needs it, such as `mix ecto.migrate`, `mix phx.server` and the automated tests.
Put the `MINESWEEPER_SECRET_KEY_BASE` variable in front of the command, as well
as the database connection URL: see [Perform the initial
setup](#perform-the-initial-setup).

### :boom: `eaddrinuse`: port 3001 is already in use

The application does not start, and its logs say `eaddrinuse` (**e**rror,
**addr**ess **in use**): another process already listens on its port. Find which
one with `sudo ss -tlpn`, as in the [SFTP exercise][sftp-ss].

If it is the backend of Revprod, listening on port 3001, you have not done the
last step of the [Revprod exercise][revprod-hide-port], which moves it to
another port. Do that step, or stop the backend and keep it from starting again
when the server boots:

```bash
$> sudo systemctl disable --now revprod-backend
```

### :boom: My systemd service does not start

Look at the last lines of its logs, with `sudo systemctl status minesweeper`.
The [troubleshooting section of the systemd exercise][systemd-troubleshooting]
explains the most common errors, such as `status=200/CHDIR`, `status=203/EXEC`
or `status=217/USER`.

You can display the full logs of your service with the following command:

```bash
$> sudo journalctl -u minesweeper
```

{% note type: tip %}

You can scroll in `journalctl` logs using the up/down arrow keys, jump directly
to the bottom with `Shift-G` (uppercase G), or back to the top with `g`
(lowercase g). Exit with `q`.

{% endnote %}

### :boom: My push is rejected, or my hook does not run

The [troubleshooting section of the automated deployment
exercise][automated-troubleshooting] explains the most common errors, such as
`branch is currently checked out` or `Working directory has unstaged changes`.

### :boom: `[emerg] could not build server_names_hash, you should increase server_names_hash_bucket_size`

Your domain name is too long for nginx's default settings. Fix it as in the
[same problem in the static site exercise][server-names-hash].

### :boom: 502 Bad Gateway

If you get a 502 Bad Gateway error in your browser, you have reached nginx, but
nginx could not reach the address in the `proxy_pass` directive of your site's
configuration:

- Is your application running? Check with `sudo systemctl status minesweeper`.
- Does your `proxy_pass` directive use the port in your configuration file?

### :boom: I forgot to fork the Minesweeper repository and I have already cloned it

You may have cloned the exercise's repository directly:

```bash
$> git remote -v
origin  https://github.com/ArchiDep/minesweeper.git (fetch)
origin  https://github.com/ArchiDep/minesweeper.git (push)
```

Then you won't have push access because this repository does not belong to you.
[Fork][fork] the repository, then change your clone's remote URL by running this
command in your clone's directory on the server (replacing `MyGitHubUser` with
your GitHub username):

```bash
$> git remote set-url origin https://github.com/MyGitHubUser/minesweeper.git
```

### :boom: I don't remember the password I used for the `minesweeper` PostgreSQL user

You can change it with the following command:

```bash
$> sudo -u postgres psql -c '\password minesweeper'
```

### :boom: PostgreSQL debugging

You can list available databases with the following command:

```bash
$> sudo -u postgres psql -l
```

You can connect to a database with the following command:

```bash
$> sudo -u postgres psql minesweeper
minesweeper=#
```

Note that the prompt has changed, because you are now connected to the
interactive PostgreSQL console. You can obtain help by typing the `\?` command
(`q` to exit the help page), or type SQL queries. For example, `\d` lists the
tables in the current database, and `select count(*) from games;` counts the
games that have been played.

Run the `exit` command when you are done to exit the PostgreSQL console.

### :boom: Updating your fork of the repository

If changes (e.g. bugfixes) are made to the original repository after you have
started the exercise, these changes will not automatically be included into your
fork of the repository. You can follow this procedure to update it.

{% callout type: exercise %}

Do this on your computer, not on your server.

{% endcallout %}

```bash
# Move into your clone of your fork of the repository.
cd /path/to/minesweeper

# Add a remote to the original repository.
git remote add upstream https://github.com/ArchiDep/minesweeper.git

# Fetch the latest changes from all remotes.
git fetch --all

# Merge the latest changes from the original repository into your branch.
git merge upstream/main

# Push the new version to your fork on GitHub.
git push origin main
```

If you have already set up the automated deployment, push to your `archidep`
remote as well. Otherwise, pull the latest changes in `/srv/minesweeper` on your
server, with `git pull`.

### :boom: `too many certificates already issued`

Certbot says that there were too many requests: you have run into a [rate limit
of the Let's Encrypt service][letsencrypt-rate-limits], which limits how many
certificates may be issued per domain per week. Notify the teacher immediately
if you run into this issue, and do not run Certbot again.

[ajax]: https://en.wikipedia.org/wiki/Ajax_(programming)
[api]: https://en.wikipedia.org/wiki/API

[automated-exercise]: {% link chapters/602-git-automated-deployment/exercise.md %}
[automated-tests]: https://en.wikipedia.org/wiki/Test_automation
[automated-troubleshooting]: {% link chapters/602-git-automated-deployment/exercise.md %}#troubleshooting
[brewscale-build]: {% link chapters/512-brewscale-deployment/exercise.md %}#build-the-application
[certbot-exercise]: {% link chapters/514-certbot-deployment/exercise.md %}
[command-line-cheatsheet]: {% link cheatsheets/command-line/cheatsheet.md %}#whats-in-this-file-cat-head-tail-less
[config-run]: {% link chapters/504-config-through-environment/exercise.md %}#run-the-application
[elixir]: https://elixir-lang.org
[elixir-install]: https://elixir-lang.org/install/#install-scripts
[elm]: https://elm-lang.org
[erlang]: https://www.erlang.org
[express]: https://expressjs.com
[fork]: https://docs.github.com/en/get-started/quickstart/fork-a-repo
[git-clone-directory]: {% link chapters/501-git-clone-deployment/exercise.md %}#create-the-deployment-directory
[git-clone-exercise]: {% link chapters/501-git-clone-deployment/exercise.md %}
[hex]: https://hex.pm
[http-caching]: https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/Caching
[json]: https://en.wikipedia.org/wiki/JSON
[laravel]: https://laravel.com
[letsencrypt-rate-limits]: https://letsencrypt.org/docs/rate-limits/
[migrations]: https://en.wikipedia.org/wiki/Schema_migration
[minesweeper]: https://en.wikipedia.org/wiki/Minesweeper_(video_game)
[mix]: https://hexdocs.pm/mix/
[npm]: https://www.npmjs.com
[path]: https://en.wikipedia.org/wiki/PATH_(variable)
[phoenix]: https://www.phoenixframework.org
[postgres]: https://www.postgresql.org
[readme]: https://github.com/ArchiDep/minesweeper#readme
[readme-configuration]: https://github.com/ArchiDep/minesweeper#configuration
[readme-updating]: https://github.com/ArchiDep/minesweeper#updating
[repo]: https://github.com/ArchiDep/minesweeper
[reverse-proxy-exercise]: {% link chapters/511-nginx-reverse-proxy-deployment/exercise.md %}
[revprod-hide-port]: {% link chapters/515-revprod-deployment/exercise.md %}#hide-the-backends-port
[server-names-hash]: {% link chapters/510-nginx-static-deployment/exercise.md %}#emerg-could-not-build-server_names_hash-you-should-increase-server_names_hash_bucket_size
[sftp-exercise]: {% link chapters/410-sftp-deployment/exercise.md %}
[sftp-nodejs]: {% link chapters/410-sftp-deployment/exercise.md %}#install-nodejs
[sftp-outdated-daemons]: {% link chapters/410-sftp-deployment/exercise.md %}#daemons-using-outdated-libraries
[sftp-postgresql]: {% link chapters/410-sftp-deployment/exercise.md %}#install-postgresql
[sftp-ss]: {% link chapters/410-sftp-deployment/exercise.md %}#optional-see-who-listens-where
[systemd-config]: {% link chapters/506-systemd-deployment/exercise.md %}#put-the-configuration-in-a-file
[systemd-exercise]: {% link chapters/506-systemd-deployment/exercise.md %}
[systemd-troubleshooting]: {% link chapters/506-systemd-deployment/exercise.md %}#troubleshooting
[systemd-user]: {% link chapters/506-systemd-deployment/exercise.md %}#create-a-dedicated-user
[tests-source]: https://github.com/ArchiDep/minesweeper/tree/main/test
