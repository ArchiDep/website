# Tutor notes: 602 Set up an automated deployment with Git hooks

## Starting point

- 514 Provision a TLS certificate with Certbot and Let's Encrypt: Guess It
  behind nginx at `https://guessit.jde.archidepN.ch`. A student without HTTPS can
  do the exercise over `http://`: nothing in it depends on the certificate.
- 501 Deploy a web application with Git: the clone in `/srv/guessit`, owned by
  the student, with `origin` pointing to their fork on GitHub.
- 504 Configure a web application through environment variables: the
  configuration out of `server.js`, and `git status` clean in `/srv/guessit`.
- 506 Manage a web application with systemd as a Process Manager: the
  `guessit` service, run as the `guessit` user, which reads `/srv/guessit` as
  "other"; production mode, without `--watch`.
- 405 Meet your server: the student's passwordless `sudo`.
- 203 Collaborating with Git and 204 Hello GitHub: remotes, `git push`, and two
  remotes not syncing.
- 601 Git Hooks: what a hook is, the `hooks` directory, the execute permission,
  hooks not cloned, server-side hooks running on the repository that receives
  the push with their output on `remote:` lines, and pushing to the server as
  one of two ways of deploying on a push.

The student's fork is cloned on their computer as `guessit-ex`, and their SSH
key lets them log in to their server. The page's examples use the user `jde`,
the IP address `W.X.Y.Z` and the hostname `jde.archidepN.ch`.

## Learning objectives

Deploying with a `git push` from the computer straight into `/srv/guessit`: a
second remote over SSH, Git's refusal to update a checked-out branch,
`receive.denyCurrentBranch updateInstead`, and a `post-receive` hook that runs
`npm ci` and `sudo systemctl restart guessit`. The page's "What have I done?"
states what the student should understand afterwards.

Optional ("Tell me more" callouts): what the work tree and the index of Git's
refusal message are, bare repositories, and the limits of this deployment (the
hook not versioned, the downtime of each restart, a broken version staying
deployed).

Not in the exercise: creating a bare repository, `GIT_DIR` and `GIT_WORK_TREE`,
the hook's standard input (the refs pushed), other server-side hooks
(`pre-receive`, `update`, `push-to-checkout`), rolling back a deployment,
deploying without downtime, restricting `sudo` to the restart command, and
deploying from GitHub with a webhook, which 601 compares with this exercise's
push to the server as another strategy. The hook runs after a push of any
branch, but only a push to `main`, the branch checked out in `/srv/guessit`,
changes the files there.

Git runs a hook triggered by a push in the `.git` directory, with `GIT_DIR` set
to `.`, which is why the hook starts with `cd /srv/guessit`. A Git command added
to the hook after that `cd` would still use `GIT_DIR=.`, and fail.

## Where it leads

This is the last exercise on the deployment of Guess It that the student has
built by hand since 410, run by systemd behind nginx, just before the graded
exercise, which deploys a new application the same way. In particular:

- "Deploy a web application with Docker Compose" runs a second Guess It on the
  same server, in containers and from a clone of its own. This deployment stays
  as it is, and is what the second one is compared with.
- "Platform-as-a-Service (PaaS)" and the deployments to hosting platforms deploy
  on a push too, but on a push to GitHub, which notifies the platform with a
  webhook, and with the build and the restart done by the platform.

## Key steps

- **"Make a change to deploy"**. A changed navigation bar title in `server.js`,
  committed alone on the computer, not pushed to GitHub.
- **"Add your server as a remote"**.
  Question before: "Your server is reached with SSH. Which user and which key
  will Git use to connect?" (The username in the URL, and the student's usual
  SSH key.)
  Expected after: `git remote -v` lists `archidep` and `origin`.
- **"Push to your server"**. The push is refused on purpose; the page explains
  why right after it.
  Expected: `! [remote rejected] main -> main (branch is currently checked
out)`.
  Question after: "Which machine printed the lines starting with `remote:`?"
  (The server.)
- **"Let a push update your deployment"**.
  Question before: "Why does your deployment need a clean `git status` for
  this?" (Updating the files would lose an uncommitted change.)
  Expected: `git config receive.denyCurrentBranch` prints `updateInstead`.
- **"Push again"**. The page asks whether the site shows the new title, with its
  answer on the page while the student works.
  Expected: the push accepted, and the old title still in the browser.
- **"Add a `post-receive` hook"**.
  Expected: `git log --oneline -1` on the server shows the new commit; the hook
  `-rwxr-xr-x`, owned by the student.
  Question before: "Which user will run this hook, and why does it need `sudo`?"
  (The student, who pushes; restarting a service is for `root`.)
- **"Deploy with a push"**.
  Expected: `remote:` lines with `npm ci`'s output and `Deployment successful`,
  and the second title in the browser.
  Question after: "Which user ran `npm ci` on your server?" (The student, who
  pushed.)
- **"Look at what the push changed"**. The page asks whether the `guessit` user
  can modify the new `server.js`, with its answer on the page while the student
  works.
  Expected: the service active since the push; `server.js` owned by the student,
  `-rw-r--r--`.
- **"Keep GitHub up to date"**. The page asks whether the fork on GitHub has the
  new title, with its answer on the page while the student works.
  Expected: `git status` on the computer two commits ahead of `origin/main`, then
  a push to `origin`.

## Common pitfalls

- **The student types the commands of a step on the wrong machine**, such as
  `git config` on the computer, which then succeeds in the local repository
  and changes nothing on the server. Hint: which repository must accept the
  push?
- **The student edits `server.js` on the server to change the title**, which
  makes the next push fail with uncommitted changes, or commits there. Hint:
  where is the code changed in this deployment, and how does it reach the
  server?
