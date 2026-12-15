# Tutor notes: 706 Deploy a web application with Docker Compose

## Starting point

- 705 Docker Compose: services, `docker compose up`, `ps`, `logs` and `down`,
  `.env`, and services reaching each other by name. Its notes hold the
  vocabulary and the misconceptions this exercise practises against.
- 702 Containerize a web application using Docker: writing a Dockerfile and a
  `.dockerignore` file, publishing a port, Docker Desktop on the computer and
  Docker installed on the server, where `docker` needs `sudo`. Having finished
  the Brewscale container is not required, only the two installations.
- 703 Docker Isolation: networks, bind mounts and named volumes.
- 504 Configure a web application through environment variables: the student's
  fork of Guess It reads `PORT` and `DATABASE_URL` from the environment.
- 410 Deploy a web application with SFTP: `schema.sql`, the shape of the
  database URL, and `openssl rand -hex 16` to generate a password.
- 506 Manage a web application with systemd as a Process Manager, and 511 Deploy
  a web application with nginx as a reverse proxy: the Guess It that already runs
  on the server, which this exercise leaves as it is, and the steps of an nginx
  site.

The first half is done on the student's computer (in the WSL on Windows), the
second on the server over SSH. The page's examples use the user `jde` and the
hostname `jde.archidepN.ch`.

## Learning objectives

Describing an application and its database in one file, and running that file
unchanged on two machines. The student writes the Dockerfile of Guess It, the
`db` and `app` services, the `.env` file with the password, and `init.sql`, which
creates the table; sees data disappear with a container, then keeps it in a named
volume; and deploys the same repository on the server, behind the nginx already
there. The page's "What have I done?" states what the student should understand
afterwards, and its "Compare with your other deployment" table maps each part to
what they did by hand with systemd.

The student writes the Dockerfile and the Compose file from lists of
requirements, with links to the reference documentation. Their solutions, in four
boxes (the Dockerfile, the Compose file before the volume, with it, and with the
optional improvements), are left out until the class has covered the chapter. The
volume and the nginx site are given in full on the page. The boxes titled "Check
your answer" are on the page while the student works.

Optional: copying `package.json` first for the build cache, waiting for the
database (an appendix of 705), HTTPS, and all of "Going further" (a configurable
port, three instances behind an nginx container, two networks).

Not in it: Compose secrets beyond a "more" note, publishing the image to a
registry, backing up the volume, moving the data of the systemd deployment into
the container, changing the password or the table of an existing database,
deploying on a push, and replacing the systemd deployment.

## Where it leads

It ends the Docker section, and is the last deployment on the student's own
server. Nothing later builds on the result. In particular:

- "Platform-as-a-Service (PaaS)" and "Deploy web applications with a database to
  Render" hand to a platform what the student does here themselves: the second
  has it build an image from a Dockerfile.

## Key steps

- **"Requirements"**. Expected: both lines printed by `grep` have `process.env`.
- **"Create a `.dockerignore` file"**.
  Question after: "Who could read your password if `.env` were in the image?"
  (Anyone who has the image.)
- **"Create a Dockerfile"**. The same shape as Brewscale's in 702, without a
  user to create, since the image has one, and without a compilation.
  Question before: "Which steps of your Guess It deployment does the Dockerfile
  repeat?"
  Question after: "Why does `USER` come after the dependencies are installed?"
  (The `node` user cannot write in the directory, which belongs to `root`.)
  Expected: `docker build -t guessit .` ends without an error. The image is not
  run by itself.
- **"Choose a password"**.
  Question before: "Why tell Git to ignore the file before creating it?"
  Expected after: one `DB_PASSWORD=` line of 32 characters, and no `.env` in
  `git status --short`.
- **"Prepare the table"**.
  Question after: "Which parts of `schema.sql` does the PostgreSQL image do for
  you?" (The user and the database.)
- **"Write the database service"** and **"Run the database"**.
  Question before: "Which two of your files does the database service need, and
  how does it get each?" (The password of `.env`, through a variable; `init.sql`,
  through a bind mount.)
  Expected: `running /docker-entrypoint-initdb.d/init.sql`, `CREATE TABLE`, and
  `ready to accept connections` at the end.
- **"Describe the application"**. The page asks whether the host of the database
  can be `localhost`, with its answer in a box.
  Question before writing `ports`: "In `-p 8080:3000`, which port was on your
  computer?" (The first.)
- **"Run everything"**.
  Expected: `Guess It is listening on http://localhost:3000` in the logs, and the
  game at `http://localhost:12000` with an empty leaderboard.
  Question after: "The log says port 3000. Why do you use 12000?" (3000 is the
  container's own port; 12000 is the published one.)
- **"Run the services in the background"**.
  Expected: two services `Up`; only `app` has a published port.
- **"Keep the data"**. The page has the student lose a victory on purpose, then
  asks why, with its answer in a box.
  Question before the first `docker compose down`: "Your victory survived
  `Ctrl-C`. Will it survive this?"
  Expected after adding the volume: `Volume guessit-docker_db-data Created` and
  the container of `db` recreated, with an empty leaderboard again, since the
  volume is new. The next victory survives `down`.
  Question after: "Why is `init.sql` a bind mount, and `db-data` a volume?" (The
  student edits the first; only PostgreSQL uses the second.)
- **"Commit and push your changes"**. Expected: five files, without `.env`.
- **"Clone your repository"** and **"Configure the deployment"**.
  Question before: "Which file will be missing from your clone?" (`.env`.)
  Question after: "Must the password be the same as on your computer?" (No, they
  are two separate databases.)
- **"Run the services"**, on the server. The page asks why nothing conflicts with
  the Guess It and the PostgreSQL already there, with its answer in a box.
  Question before: "What do you need to install on the server for this
  deployment?" (Nothing more than Docker: Node.js and PostgreSQL are in the
  images.)
- **"Put nginx in front"**.
  Question before: "Do you need a new DNS record for this site?" (No, the
  wildcard covers it.)
  Expected: Guess It at `http://guessit-docker.jde.archidepN.ch`, with an empty
  leaderboard, while `https://guessit.jde.archidepN.ch` keeps its own.
- **"Compare with your other deployment"**.
  Question after: "If you got a new server, what would you have to do for each of
  the two deployments?"
- **"Run several instances"** (optional, on the computer). The first attempt
  fails on purpose with `port is already allocated`; the page asks why, with its
  answer in a box.
  Expected once the `lb` service is added: `X-Instance` changes from one request
  to the next.
  Question after: "Why can the three instances all listen on port 3000, when
  your baristas could not share a port?" (Each container has its own network.)
- **"Separate the networks"** (optional).
  Expected: netcat connects to `db` from `lb` before, and says `bad address 'db'`
  after. Guess It still works.
  Question before: "Which service has to be in both networks?" (`app`.)

## Common pitfalls

- **`connect ECONNREFUSED` that does not go away, with port 12000 in the
  error**: the URL of the database has the application's published port. Hint:
  which port does PostgreSQL listen on in its container?
- **A `db-data` directory appears in the project**: the volume was written
  `./db-data`, which is a path, so it is a bind mount. Hint: how does Compose
  tell a name from a path?
