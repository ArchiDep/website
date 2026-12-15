# Known issues

This document records known bugs and limitations in the dashboard application
that have been identified but deliberately **deferred** — each is something to
come back to and decide what to do about, rather than a task already scheduled
in a plan. Add a level-2 heading per issue, describing the symptom, the cause,
and the options for resolving it.

<!-- START doctoc generated TOC please keep comment here to allow auto update -->
<!-- DON'T EDIT THIS SECTION, INSTEAD RE-RUN doctoc TO UPDATE -->

- [A handful of process tests fail intermittently under full-suite load](#a-handful-of-process-tests-fail-intermittently-under-full-suite-load)
- [Deleting a student who has logged in fails](#deleting-a-student-who-has-logged-in-fails)
- [A reference link nothing defines is rendered as its own source text](#a-reference-link-nothing-defines-is-rendered-as-its-own-source-text)
- [Re-recording the current edition's manifest fails to compile](#re-recording-the-current-editions-manifest-fails-to-compile)
- [A code block with a blank line breaks a slide's speaker notes](#a-code-block-with-a-blank-line-breaks-a-slides-speaker-notes)
- [The course's TypeScript asserts types the compiler cannot check](#the-courses-typescript-asserts-types-the-compiler-cannot-check)
- [Two columns the code requires are nullable in the database](#two-columns-the-code-requires-are-nullable-in-the-database)

<!-- END doctoc -->

## A handful of process tests fail intermittently under full-suite load

Several tests that drive a process and wait for a message fail every few full
`mix test` runs, always with `assert_receive` timing out on an **empty** mailbox
rather than with a wrong value. The same tests pass consistently when their file
or directory is run on its own, and adding load makes them more likely: measured
over three full-suite runs each, before and after an unrelated change, the rate
was 0–2 failures per run either way.

Observed so far, most to least often:

- `ArchiDep.CourseSiteWatcherTest` — "asks for a build when it is one a build
  reads" and "asks once per change, the coalescing being the rebuilder's", both
  on `assert_receive {:proxy, ^rebuilder, {:cast, :request}}`.
- `ArchiDep.Servers.ServerTracking.ServerManagerTest` — "have a server manager
  check open ports (and report any problems)", on `assert_receive :done`.
- `ArchiDep.Servers.ServerTracking.ServersOrchestratorTest` — "starts a
  supervisor for each server to track on boot".
- `ArchiDep.Servers.Ansible.Pipeline.AnsiblePipelineQueueStoreTest` —
  "mark_incomplete_runs_as_timed_out/0 times out every pending and running run
  and leaves terminal runs alone".

For the watcher tests there is a concrete hypothesis, not yet confirmed.
`CourseSiteWatcher.init/1` returns `{:continue, :watch}`, and the
`handle_continue` starts a **real** `FileSystem` watcher on the test's `tmp_dir`
— on macOS an OS-level port process. The test sends its `:file_event` straight
after `start_supervised!`, so that message queues behind the `handle_continue`;
if starting the port takes longer than the 500 ms `assert_receive_timeout` set
in `test_helper.exs`, the assertion times out before the watcher ever looks at
the event. Nothing in these tests needs a real watcher: they drive `handle_info`
directly.

Decision to make, once the cause is confirmed for each test: either give the
watcher a **synchronisation barrier** in the test (a `:sys.get_state/1` before
sending the event forces the `handle_continue` to finish first), or **inject the
`FileSystem` start** behind a façade the way `ArchiDep.Cmd` and `ArchiDep.Clock`
are injected, so no test spawns a real watcher at all. The latter is the more
thorough fix and would also stop the suite touching the filesystem watcher API.
The other three tests need the same "what is this actually waiting for, and what
makes it slow under load" pass before assuming they share a cause; raising the
global timeout would hide the symptom without answering that.

## Deleting a student who has logged in fails

`ArchiDep.Course.UseCases.DeleteStudent.delete_student/2` deletes the `students`
row directly. Once a student has logged in for the first time, the accounts
context links a `user_accounts` row to them: the account's `student_id` column
points at the student, and the student's `user_account_id` points back at the
account.

Deleting such a student fails at the database level. The
`user_accounts.student_id` foreign key is `ON DELETE SET NULL` (migration
`20250622155746_link_user_accounts_to_students_and_add_active_flags`), so
deleting the student nilifies the account's `student_id`. But a check constraint
requires every non-root account to keep a `student_id` (`root <> (student_id IS
NOT NULL)`, migration `20250914160945_add_root_vs_student_check_constraint`), so
the nilification violates it and the whole transaction is rolled back with a
constraint error that the use case does not handle gracefully.

In practice this means a student can only be deleted **before** they have ever
logged in. The use case also carries a `# TODO: shut down server` comment,
suggesting the full deletion story (what happens to the account, sessions and
any provisioned server) is not yet designed.

Decision to make: either **block** the deletion explicitly with a clear domain
error when the student has a linked account (and document that the account must
be removed first), or **support** it by tearing down the linked account (and its
sessions/servers) as part of the same transaction.

Coverage note: `delete_student_test.exs` therefore covers only the unlinked
case; the linked case has no test pending this decision.

## A reference link nothing defines is rendered as its own source text

A build fails on an asset that is not there and on a `{% link %}` that names no
page, but `[unattended upgrades][linux-unattended-upgrades]` with no matching
definition is not an error anywhere: Markdown renders it as that literal text,
the build reports nothing, and the page ships with the brackets showing.

Four documents carried one for some time before a reader noticed. The cause was
`ArchiDep.CourseSite.Renderer.Source.link_references/1` ending its scan at the
blank line the formatter puts between a plain definition and one whose
destination is still `{% link %}`, so the definitions above it reached no
fragment. That is fixed, but the class of mistake is not: a typo in a reference
name, or a definition deleted with the last prose that used it and still
referenced from a note, fails just as quietly.

The check is small — render every page, strip code blocks and tags, and look for
`][name]` in what is left, which is what found these four. Decision to make:
whether it belongs in the build as a hard failure beside the asset and `{% link
%}` checks, or in the link checker, and whether it can distinguish a genuine
unresolved reference from prose that merely looks like one (a regular expression
or a `chmod [reference...][operator]` synopsis in running text rather than in a
code block).

## Re-recording the current edition's manifest fails to compile

[What the new edition owes](../../docs/rollover.md#what-the-new-edition-owes)
says that when a page of the edition being taught is renamed or dropped, its
manifest in `course/archives` is recorded again with
`mix archidep.course_site.archives`, in the same change. That command cannot
run at that moment. The task has `@requirements ["compile"]`, and compiling
`ArchiDep.CourseSite.Archives` builds the mapping of **every** manifest in the
directory against the course, the current edition's included. The manifest
still names the page that just went away, so the compilation raises:

```text
Edition 2026 published "/course/202-git-branching/slides/", which the course no longer holds; say where it went in course/archives.yml, or declare it gone
```

`archives.yml` is no way out: the same document says the current edition must
not be declared there. The workaround is to move the current edition's manifest
out of `course/archives`, run the task, which then compiles and writes it anew,
and check the diff against the old one.

Decision to make: either have the compile-time mapping **skip the manifest of
the edition this checkout holds**, which by the documented rule owes nothing
and can only ever be stale in this way, or keep the check and **document the
workaround** in the rollover guide. The first matches what the guide already
says; the second keeps a stale current manifest a hard error rather than
something only the task notices.

## A code block with a blank line breaks a slide's speaker notes

In a deck, a fenced code block in the speaker notes (after `**Notes:**`) that
contains a blank line — or a line of only whitespace, such as the empty context
line of a `git diff` — renders wrongly from that line on. Everything after it is
parsed as Markdown again: a `# comment` line becomes a heading, and the text
that follows can come out in bold or as a paragraph. A code block without a
blank line renders fine, and so does a code block with blank lines on the slide
itself.

The cause is how reveal.js's Markdown plugin builds a slide
(`createMarkdownSlide` in `reveal.js/plugin/markdown/plugin.js`): it renders the
notes to HTML with `marked`, wraps that HTML in an `<aside class="notes">`, puts
it back into the slide's Markdown, and then renders the whole slide as Markdown.
In that second pass the `<aside>` is an HTML block, and an HTML block ends at
the first blank line. The blank line inside the rendered `<pre><code>` ends it,
and the rest of the notes is parsed as Markdown.

Nothing reports it: the build succeeds, and the notes are only wrong in the
browser. The workaround is to keep blank lines out of code blocks in speaker
notes — show a shorter excerpt of the output, or put the block on the slide.

Decision to make: either **check it in the build**, failing on a blank line
inside a fenced code block in a slide's notes as it fails on a missing asset, or
**fix the rendering**, with a reveal.js plugin that renders the notes itself and
keeps their HTML out of the second Markdown pass. The check is simpler and also
catches the whitespace-only lines that are hard to see in an editor; the fix
removes the restriction altogether.

## The course's TypeScript asserts types the compiler cannot check

The [TypeScript guidelines][course-typescript-guidelines] forbid any assertion
that can lie to the compiler: a type assertion (`as Type`) or a non-null
assertion (`value!`). The course's TypeScript, under `course/src` and
`course/diagrams`, still holds 43 of them across 21 files. Each one compiles
whether or not its claim is true, so a wrong claim surfaces only at runtime.

They are of four kinds:

- **A DOM node narrowed to a more precise type** (`as HTMLElement`, `as
Element`, `as HTMLDialogElement`, `as HTMLCollectionOf<HTMLElement>`): in
  `randomize.ts`, `search.ts`, `lightbox.ts`, `cloud-server.tsx`, and the
  diagram build (`actions.ts`, `becomes.ts`, `processes/actions.ts`, `svg.ts`).
  A `cloneNode` or an `IntersectionObserver` entry's `target` is typed more
  loosely than what it is. An `instanceof` check narrows it truthfully.
- **An element of the page assumed to exist** (`querySelector(…)!`,
  `childNodes[0]!`): seven in `search.ts`, on markup the script builds from its
  own templates. The [`required`][course-utils] helper it already uses elsewhere
  fails with a message instead.
- **An array index assumed to be in range** (`a[i]!`, `.at(-1)!`): in
  `diagrams/runtime/motion.ts`, `diagrams/runtime/shapes.ts`, the coffee-queues
  simulation and view, and `diagrams/machine-boot-opaque.ts`. They come from
  `noUncheckedIndexedAccess` typing an index as possibly `undefined`. A loop
  over the elements, or a check that throws, removes them.
- **A value of a type the code cannot otherwise state**: `getNotesMode() as
boolean` and `window as any` in `slides.ts`, `row as Row` in coffee-queues,
  `codeElement as Randomized` in `randomize.ts`, the match metadata of a search
  result in `search.ts`, `Object.keys(…) as Operation[]` in
  `diagrams/machine/trace.ts`, `definition as DiagramDefinition` in
  `diagrams/build/cli.ts`, `this.#states.get(key) as T` in
  `diagrams/build/builder.ts`, and `server.address() as AddressInfo` in the
  static server. These need the most thought: some want an `io-ts` codec, some a
  narrower type upstream, and the two that work around reveal.js's types, a
  declaration of what reveal.js actually accepts.

One of the 43, `[] as readonly (readonly [number, number])[]` in `randomize.ts`,
widens an empty array and cannot lie. A lint rule flags it all the same, and an
annotation says it as well.

**Nothing enforces the rule**, which is why it was broken again while it went
unwritten: the repository has no ESLint, and `npm run typecheck` accepts every
assertion. The rule needs to be enforced as well as written:

- Add ESLint with [typescript-eslint][typescript-eslint] to `course`, with
  `@typescript-eslint/consistent-type-assertions` set to `{ assertionStyle:
'never' }` and `@typescript-eslint/no-non-null-assertion`. `as const` and
  `satisfies` stay allowed under both, as the guidelines allow them.
- Run it from `npm run check` in `course`, and as a step of the `build-site` job
  of [`build.yml`][build-workflow] beside the formatting check, so that a new
  assertion fails CI.
- Fix the 43 above first, or switch the rules on with the existing ones
  suppressed one by one, so that CI passes from the first run and the
  suppressions are the list of what is left.

## Two columns the code requires are nullable in the database

`ansible_playbook_runs.server_id` and `servers.username` are created with
`null: true`, by migrations
`20250613102145_add_ansible_playbook_runs_and_events` and
`20250608181323_add_servers`. The code treats both as required: each schema
types the field as never `nil` (`UUID.t()` and `String.t()`) and lists it in its
changeset's `validate_required`.

Nothing goes wrong as long as every write goes through those changesets. A write
that bypasses them, such as an `update_all`, a data migration or manual SQL, can
store a `NULL` that code relying on the type then trips over.

Neither nullability looks intended. The `server_id` foreign key is
`ON DELETE CASCADE`, so deleting a server never needs to clear it, and nothing
suggests a server without a username. A local development database held no
`NULL` in either column (12 runs, 3 servers), which is weak evidence; production
has not been checked.

Decision to make: either **add a migration** making both columns `NOT NULL`,
after checking production for `NULL`s, since the migration fails if any exist
and those rows would have to be repaired or deleted first; or, if either turns
out to be intended, **make the schema say so**, typing the field as possibly
`nil` and dropping it from `validate_required`.

[build-workflow]: ../../.github/workflows/build.yml
[course-typescript-guidelines]: ../../course/CONTRIBUTING.md#general-coding-guidelines
[course-utils]: ../../course/src/assets/utils.ts
[typescript-eslint]: https://typescript-eslint.io
