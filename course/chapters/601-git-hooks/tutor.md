# Tutor notes: 601 Git Hooks

## Scope

The slides are a short version of the subject page, with the same topics in the
same order and three diagrams; the subject page holds the explanations. Only the
subject page holds the commands: a walk-through that creates a `pre-commit` hook
in a new repository (`echo` into `.git/hooks/pre-commit`, `chmod +x`, then a
commit that prints the hook's output first) and the listing of the sample
hooks. It also holds the comparison table of the two ways of deploying, a
"Tell me more" note on `core.hooksPath` as the way a team shares hooks, and
references.

What a hook is: a program Git runs when an action happens, found by its exact
name in `.git/hooks` and run only if executable. The `.sample` files are
executable but inert because of their names. Five hooks are named, with when
each runs: `pre-commit`, `commit-msg`, `pre-push`, `pre-receive`,
`post-receive`.

Where a hook runs (on the machine where Git performs the action: client-side
hooks on the computer, server-side hooks on the repository that receives a
push, with their output sent back on `remote:` lines); before or after the
action (a failing `pre-` hook prevents the action, a `post-` hook runs once it
has happened); and hooks not being cloned, for security.

The last part presents two ways of deploying on a push as two strategies in
use, neither better in general: pushing straight to the server that runs the
application, where a `post-receive` hook deploys (what "Set up an automated
deployment with Git hooks" does, and how Heroku's `git push heroku main` works,
with the build done before the push is taken so that a failed build refuses the
push), and pushing to GitHub, which sends a webhook, an HTTP request, to a
hosting platform that fetches the code from GitHub and deploys it. The subject
page's table compares where the push goes, what triggers the deployment, who
can deploy, where the output appears, whether a failed deployment can refuse
the push (yes when pushing to the server, no with a webhook), and how the
deployment gets the code.

## Left out

Taught later:

- Hosting platforms, how they build and run an application, and connecting one
  to a GitHub repository: "Platform-as-a-Service (PaaS)", "Deploy static sites
  to GitHub Pages", "Deploy static sites to Netlify" and "Deploy web
  applications with a database to Render".

Not in the course: the hooks beyond the five named; the arguments and standard
input a hook receives; bare repositories beyond a "Tell me more" callout of the
exercise; tools that install hooks for a team; the content of a webhook request,
its secret and its signature; registering a webhook by hand; GitHub Actions,
continuous integration and CI/CD pipelines; how GitHub enforces protected
branches; and Heroku beyond its `git push` model.

## Key concepts and vocabulary

- **Hook**: a program Git runs at a given moment, picked by its name.
- **Git directory**: `.git`, where the hooks are, as opposed to the working
  directory.
- **Client-side** and **server-side** hooks: run on the computer that commits
  and pushes, or on the repository that receives the push.
- **`pre-` and `post-` hooks**: before the action, able to refuse it, or after
  it, unable to.
- **`remote:` lines**: what a server-side hook prints, sent back to the
  terminal of whoever pushed.
- **Webhook**: an HTTP request a web service sends to another one when
  something happens.
- **Pushing to the server** and **pushing to GitHub, with a webhook**: the two
  ways of deploying on a push, the course's own names for them.

## Misconceptions

- **Misconception:** a webhook is a kind of Git hook.
  **Correction:** a Git hook is a program Git runs; a webhook is an HTTP request
  sent by a web service such as GitHub. Git plays no part in a webhook.
  Question that reveals it: "Which program runs when GitHub notifies a
  platform?"
- **Misconception:** a clone brings the repository's hooks.
  **Correction:** hooks are in the Git directory, not in the history, so a clone
  never brings them, on purpose.
- **Misconception:** a `post-receive` hook runs on the computer of whoever
  pushed, since that is where the output appears.
  **Correction:** it runs on the machine that receives the push; its output is
  sent back on `remote:` lines.
- **Misconception:** a failing `post-receive` hook cancels the push.
  **Correction:** the push has already been taken; only a `pre-receive` hook can
  refuse it.
- **Misconception:** pushing to the server is an older or worse way than a
  webhook, or the reverse.
  **Correction:** the course presents them as two strategies, each suiting some
  projects; the table compares them on facts, not on quality.
- **Misconception:** the `.sample` hooks are inert because they are not
  executable.
  **Correction:** they are executable; their names are what keeps Git from
  running them.

## Used in

Every deployment on a push in the rest of the course relies on this chapter's
distinction between pushing to the server and pushing to GitHub. In particular:

- "Set up an automated deployment with Git hooks" adds the server as a remote,
  and writes a `post-receive` hook that installs the dependencies and restarts
  the service; its `remote:` lines are the hook's output.
- "Platform-as-a-Service (PaaS)" refers back to the two ways of deploying with
  a push.
- "Deploy static sites to Netlify" and "Deploy web applications with a database
  to Render" deploy on a push to GitHub; Netlify's command line tool prints that
  it creates "Netlify GitHub Notification Hooks", which are webhooks.
