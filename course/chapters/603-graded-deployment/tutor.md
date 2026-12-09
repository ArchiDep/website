# Tutor notes: 603 Deploy Minesweeper, a Phoenix (Elixir) web application with a PostgreSQL database

## Starting point

Every part of this exercise repeats a part of an earlier one, done for Guess It,
with a new application. The page links each step to that exercise:

- 410 Deploy a web application with SFTP: PostgreSQL and Node.js installed, a
  database user and database created by Guess It's `schema.sql`, and
  `sudo ss -tlpn` to see who listens where.
- 501 Deploy a web application with Git: a deployment directory in `/srv`, owned
  by the student, holding a clone of their fork over HTTPS.
- 503 Unix Environment Variables, and 504 Configure a web application through
  environment variables: configuration in variables, given in front of a
  command, and `PATH`.
- 506 Manage a web application with systemd as a Process Manager: a dedicated
  system user, a directory opened to its group, a configuration file in `/etc`
  only `root` can read, a unit file, and its troubleshooting section.
- 510 Deploy a static site with nginx and 511 Deploy a web application with nginx
  as a reverse proxy: a site's file, its link, `nginx -t`, and `proxy_pass`.
- 512 Horizontally scale a web application with nginx as a load balancer, if
  done: the first application of the course that had to be built before it ran.
- 514 Provision a TLS certificate with Certbot and Let's Encrypt: one
  certificate for all the student's sites.
- 515 Deploy a multi-component web application with nginx, if done: its last
  step moves Revprod's backend off port 3001, which this exercise uses for
  testing.
- 601 Git Hooks and 602 Set up an automated deployment with Git hooks: a second
  remote to the server, `receive.denyCurrentBranch updateInstead`, and a
  `post-receive` hook.

Already on the server: Guess It at `https://guessit.jde.archidepN.ch` on port
3000, nginx, PostgreSQL, Node.js, and, if those exercises were done, Brewscale's
baristas on ports 4200 to 4203 and Revprod on 4300 and 4301. The page's
examples use the user `jde` and the hostname `jde.archidepN.ch`.

The page gives no new walkthrough for most steps: it names the earlier exercise
and states what differs, and the project's README gives the application's own
commands. The README is generic, not written for the course; the page warns that
some of its commands must be adapted and some are not needed.

The course's reference deployment runs at `https://minesweeper.archidep.ch`.
The page's introduction links it, for students to play the game before they
deploy their own.

## Learning objectives

Deploying, without step-by-step instructions, an application in a language the
student has never deployed: reusing each part of Guess It's deployment, and
working out what a compiled application with a build step changes. The page's
"What have I done?" states what the student should understand afterwards.

The requirements at the top of the page are what the delivered deployment must
meet, each stated as a "MUST".

The page has solution boxes for the files the student writes: the configuration
file in `/etc`, the unit file, the nginx site before and after Certbot, and the
`post-receive` hook with its repository setting. They are left out until the
class has covered the chapter. The commands of the other steps are in the
README or in the earlier exercise each step names.

Not in the exercise: programming in Elixir, Phoenix or Elm (the page says the
student needs none of it), how the Erlang virtual machine works, Erlang
distribution (the release turns it off), the inside of a Mix release beyond the
page's "Tell me more", hot code upgrades, and deploying without downtime. The
"Tell me more" callouts and the steps marked "Optional" (the automated tests,
development mode) are not required.

## Where it leads

This is the last deployment the student sets up by hand on their own server.
Nothing later relies on Minesweeper itself. In particular:

- "Platform-as-a-Service (PaaS)" and "Deploy web applications with a database
  to Render" deploy on a push too, with the build and the restart done by the
  platform instead of a hook on the student's server.

## Key steps

Each step below names what it repeats and what differs; the page itself says
both.

- **"Install the requirements"**. Like 410 for PostgreSQL and Node.js, which are
  already there. Unlike Guess It, Node.js only builds the frontend. Erlang and
  Elixir are installed in the student's home, without `sudo`.
  Question after installing: "Why does your shell not find `elixir` until you
  change `~/.bashrc` and reconnect?" (`PATH` does not list its directory; 503.)
  Expected: `elixir --version` prints Erlang/OTP 29 and Elixir 1.20.5.
- **"Create the deployment directory"**. Like 501. Differs: the student's own
  fork, not the URL in the README.
  Question before: "Which URL did you clone Guess It from on your server, and
  why not the course's repository?"
- **"Perform the initial setup"**. The PostgreSQL user and database are what
  Guess It's `schema.sql` created in 410, made with other commands. Downloading
  dependencies is what `npm ci` did for Guess It; compiling is what Maven did
  for Brewscale in 512.
  Question after: "Will `git status` list `deps` and `_build`? Why?" (No, they
  are in `.gitignore`, like `node_modules`.)
- **"Optional: run the application in development mode"**. Like running Guess
  It by hand with variables in front of the command in 504. Differs: in
  development mode, the database migrations are run by hand.
- **"Run the application in production mode"**. Like the "Why not `npm run
dev`?" question of 506. Differs: production means a release, built from the
  code, rather than the code itself.
  Question after: "In 501, a `git pull` and a restart deployed a change to Guess
  It. What does Minesweeper need between the two?" (A new build.)
- **"Create a dedicated user"**. Like 506's "Create a dedicated user" and "Let
  the application read its code", with the same permissions.
  Question after: "Which `minesweeper` runs the process, and which one connects
  to the database?" (The Unix user; the PostgreSQL user.)
- **"Put the configuration in a file"**. Like 506's step of the same name.
  Differs: the variables are Minesweeper's, listed in the README, and include a
  secret key base and the public URL. The README says that its
  `config/local.exs` would be bundled in the release, which the requirements
  forbid.
  Question before choosing a port: "Which ports are already in use on your
  server, and which command tells you?" (`sudo ss -tlpn`, 410.)
- **"Create a systemd service"**. Like 506. Differs: the program to start, its
  path, and the user. The release migrates the database itself when it starts.
  Question before `ExecStart`: "Is the program systemd must start in your
  repository, or produced by the build? Where?"
  Expected after: `active (running)`, and the application answering at the
  chosen port from the server; it still runs after `sudo reboot`.
- **"Serve the application through nginx"**. Like 511, with one `location /`.
  Question before: "Which lines of Guess It's site file depend on the
  application?"
- **"Provision a TLS certificate"**. Like 514. Differs: the existing certificate
  is expanded to the new name, once, after the site works over HTTP.
  Question before: "Why is your current certificate not valid for Minesweeper?"
- **"Set up an automated deployment with a Git hook"**. Like 602's "Let a push
  update your deployment" and "Add a `post-receive` hook". Differs: the page
  lists the steps the hook adds; the README's "Updating" section has the
  commands. The hook still runs as the student, with `GIT_DIR` set as in 602.
  Question before: "602's hook installed dependencies and restarted. What must
  happen in addition to that for Minesweeper?"
- **"Test the automated deployment"**. Like 602's "Add your server as a remote"
  and "Deploy with a push", from a clone on the computer. The page suggests two
  changes: one in a backend template, one in the Elm frontend.
  Question before: "If your hook did not rebuild the frontend, which of the two
  changes would not show?" (The Elm one.)
  Expected: `remote:` lines with the build's output, then the change in the
  browser.
- **"Delivery instructions"**. An email with the application's URL, by
  Wednesday 9 December 2026 at 23:59.

## Common pitfalls

- **The service fails with `status=203/EXEC` or `Permission denied`, after
  `ExecStart` was given a `mix` command or a path in the student's home**: the
  service's user cannot enter the student's home, and `mix` is not how
  production runs. Hint: which user runs the service, and what can it reach?
  Hint: what does the README's production section say runs the application?
  Hint: 506's "Why not `npm run dev`?"
- **A push succeeds, but the change does not show**: the hook does not rebuild
  what changed, builds a different version from the one systemd runs, or does
  not restart the service. Hint: what do the `remote:` lines say the hook did?
  Hint: compare each command of the hook with the README's production and
  "Updating" sections.
- **The application cannot connect to the database although the password is
  right**: a password containing characters such as `@`, `:` or `/` breaks the
  connection URL. Hint: which characters separate the parts of the URL in the
  README's table?
- **`mix` fails on files it cannot write, after a command was run with `sudo`**:
  part of the clone belongs to `root`. The page says not to use `sudo` for
  `git clone`, `mix` or `npm`. Hint: who owns the files in `_build` or `deps`,
  according to `ls -l`?
- **The student mixes up the Unix `minesweeper` user and the PostgreSQL one**,
  such as creating the Unix user with `createuser`, or expecting the Unix
  user's password to be the database's. Hint: 506's question of which
  `guessit` runs the process and which connects to PostgreSQL.
