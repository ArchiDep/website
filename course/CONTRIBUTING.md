# Contributing

Please read this document to understand how the ArchiDep course material site is
structured and what guidelines to follow when contributing.

The adjacent [`AGENTS.md`](./AGENTS.md) file contains additional instructions
for AI assistants and automated agents.

<!-- START doctoc generated TOC please keep comment here to allow auto update -->
<!-- DON'T EDIT THIS SECTION, INSTEAD RE-RUN doctoc TO UPDATE -->

- [Overview](#overview)
  - [Integration With Other Components](#integration-with-other-components)
  - [Standalone Mode](#standalone-mode)
- [Site Structure](#site-structure)
  - [Exercise Scripts](#exercise-scripts)
- [Course Material](#course-material)
  - [Writing Guidelines](#writing-guidelines)
  - [Document Types](#document-types)
  - [File Naming Conventions](#file-naming-conventions)
  - [Document Front Matter](#document-front-matter)
  - [Progress Tracking](#progress-tracking)
  - [Tutor Notes](#tutor-notes)
  - [Special Tags and Features](#special-tags-and-features)
    - [Notes](#notes)
    - [Callouts](#callouts)
      - [Tell Me More](#tell-me-more)
    - [Side-by-Side Columns](#side-by-side-columns)
    - [Solutions](#solutions)
    - [Architecture Diagrams](#architecture-diagrams)
    - [File Maps](#file-maps)
    - [Logic Circuits](#logic-circuits)
    - [Forced Markdown](#forced-markdown)
    - [Code Blocks](#code-blocks)
    - [Cloud Server Widget](#cloud-server-widget)
    - [Randomized Values](#randomized-values)
    - [Interactive Git Diagrams](#interactive-git-diagrams)
- [General Coding Guidelines](#general-coding-guidelines)
- [Site Implementation](#site-implementation)
  - [Who Renders This](#who-renders-this)
  - [Build Output & Asset URLs](#build-output--asset-urls)
  - [JSON Exports](#json-exports)
  - [Client-Side Architecture](#client-side-architecture)
  - [Lightbox](#lightbox)
  - [Search](#search)
  - [Slides](#slides)
  - [PDF Generation](#pdf-generation)
  - [Screenshots](#screenshots)
  - [Home Page](#home-page)
- [Formatting and Linting](#formatting-and-linting)
- [References](#references)
- [For AI Agents](#for-ai-agents)

<!-- END doctoc generated TOC please keep comment here to allow auto update -->

---

## Overview

This site contains the course materials for students of the Media Engineering
Architecture & Deployment course. It is one of the two main parts of the whole
ArchiDep website, the other part being a dashboard application for teachers and
students (see [`CONTRIBUTING.md` in the `app`
directory](../app/CONTRIBUTING.md)).

The content of the course organized into subjects, slides, exercises and
cheatsheets, a list of most of these is displayed in the sidebar. Slides are
either part of a subject, or standalone documents. Some exercises are graded.

The key features are:

- Sidebar navigation for subjects, slides, exercises and cheatsheets
- Progress tracking with visual indicators
- Responsive design for various screen sizes
- Real-time integration with the application dashboard
- Full-text search across all course materials
- Dark mode support for better readability in low-light environments
- Print-friendly styles for physical copies of course materials
- PDF generation for offline access
- JSON exports of course structure and search data for integration with the
  dashboard application

### Integration With Other Components

The overall UI (header & sidebar) is shared between the course material site and
the dashboard application to provide a seamless experience when switching
between the two. The Tailwind CSS theme for the whole website, used in both
components, can be found in the `theme` directory (see [`CONTRIBUTING.md` in the
`theme` directory](../theme/CONTRIBUTING.md)).

### Standalone Mode

The course material site can also be built and served as a standalone site
without the integration with the dashboard application. This is useful for
hosting a backup copy of the course materials, and for archival purposes (since
the dashboard functionality is only available during the current semester).

---

## Site Structure

- **Main Parts**
  - `index.md`: The home page of the course material site.
  - `images`: The files the home page shows, [referred to like any file next
    to a document](#home-page).
  - `chapters`: The main course materials, including subjects, slides and
    exercises, all identified with a simple numeric code (101, 102, 103, 201,
    202, etc).
  - `course.yml`: The definition of the overall course sections into which the
    materials are organized, and the order the cheatsheets are listed in. Both
    are things no single document states. A section may have a `description`:
    one paragraph on what the section teaches and how deep it goes. It
    introduces the section in `/llms.txt` (see [Tutor Notes](#tutor-notes)),
    where it tells an AI tutor at what level to answer.
  - `cheatsheets`: Cheatsheets for students to quickly reference key concepts
    and commands.
  - `icons`: SVG icons the course's tags draw by name.
  - `diagrams`: The [architecture diagrams](#architecture-diagrams), the
    definitions of their steps, and the partials generated from them that pages
    and decks include.
- **Important Files**
  - `src/assets/course.ts` & `src/assets/course/**/*.{ts,tsx,html}`: TypeScript
    and HTML files for client-side interactivity, such as the search dialog,
    copy-to-clipboard buttons, the cloud server widget, randomized exercise
    values, analytics and real-time integration with the dashboard. See
    [Client-Side Architecture](#client-side-architecture).
  - `src/assets/utils.ts` & `src/assets/errors.ts`: Small shared helpers and
    error types used across the client-side modules.
  - `src/assets/globals.d.ts` & `src/assets/index.d.ts`: What the client-side
    code puts on `window` for another bundle to pick up, and the modules that
    ship no types of their own. TypeScript is compiled with `noImplicitAny`, so
    an untyped global is stated in one of these rather than inferred silently at
    each use.
  - `src/assets/simgit/**/*.ts`: The stories behind the [interactive Git
    diagrams](#interactive-git-diagrams) shown in some slides and exercises.
  - `src/assets/slides.ts`: TypeScript file to set up slide presentations.
  - `src/diagrams/`: The toolchain of the [architecture
    diagrams](#architecture-diagrams), kept apart from the rest of the site so
    that it can become a project of its own: `build/` generates them, its core
    beside the vocabulary of each family, `runtime/` steps through them in a
    page or a deck, and `diagram.css` is their motion.
- **Other Things**
  - `favicons`: Favicons for various platforms and devices.
  - `src/assets/logging.ts`: Shared logging utilities for client-side scripts.
  - `src/scripts/**/*.ts`: TypeScript scripts for build-time tasks, such as
    generating PDFs and building the search index.
  - `src/shared/**/*.{ts,tsx}`: Common TypeScript code used in many client-side
    scripts and build-time tasks.
  - `build.mjs`: esbuild script bundling client-side assets.
  - `tsconfig.json`: Base TypeScript configuration file.
  - `tsconfig.assets.json`: TypeScript configuration for client-side
    assets.
  - `tsconfig.scripts.json`: TypeScript configuration for build-time scripts.

### Exercise Scripts

Some exercises have students run scripts, each tested by a script in `test/`
that plays it the way a student would:

- `chapters/102-hello-shell/treasure-hunt.sh`: The treasure hunt of "Hello
  Shell", which students set up on their own computer. Tested by
  `test/treasure-hunt.test.sh`, which CI runs on macOS and Ubuntu.
- `chapters/104-hello-ssh/avalon/`: The remote land of Avalon of "Hello SSH", on
  the SSH exercise server: the `dock` that builds it, and the `impostor` server.
  Tested by `test/avalon.test.sh`, from a student's computer against the server,
  both in Docker containers built from `test/avalon/`. CI runs it on Ubuntu.

The Avalon test also plays the treasure hunt, to bring its treasure to Avalon,
so it depends on the treasure hunt as much as on Avalon. Run both tests locally
whenever you change either script or either test, rather than waiting for CI.
Each test file says how to run it.

---

## Course Material

This section describes features and guidelines used in the actual course
materials.

### Writing Guidelines

- **Write for a student reading the page on their own, and for no particular
  sitting of the course.** A document does not know which session it falls in,
  how long that session gives it, what was done just before it, or which of the
  two classes is reading it — "this afternoon", "in a few weeks" and "as we saw
  this morning" are wrong as soon as a session moves, and the same material is
  taught twice on the same day. Situate things in the course's own order
  instead: "later in this course", "the server you will be given".
- **Speaker notes are published with the deck**, so they are written to the
  reader, in the same register as everything else: they say more than the slide
  does for whoever was not in the room. They are not instructions to the
  teacher.
- **An exercise a student plays through a program they run — the treasure hunt
  of [Hello Shell](./chapters/102-hello-shell/exercise.md), the land of Avalon
  of [Hello SSH](./chapters/104-hello-ssh/exercise.md) — is guided by that
  program, not by its page.** The running exercise is the one home of its own
  step-by-step instructions: it is where the student is, it tells them what to
  do next and it carries its own hints. Its page says how to start it, what
  kinds of things it makes them do, and what is left to do once it is over —
  plus its [solutions](#solutions), which are hidden until revealed.
- **An exercise's "Troubleshooting" section is always its last section**, after
  "What have I done?" and after any optional or extra section (a clean-up, an
  architecture diagram, a challenge). It is reference material a student jumps
  to when something breaks: at the end, it stays out of the way of a student who
  succeeds, and it is in the same place on every page. Write each problem as a
  `###` heading naming what the student sees, the error message itself where
  there is one, and the fix under it. The [tutor notes](#tutor-notes) list the
  section by those headings.
- **Every heading of an exercise starts with an emoji**, at every level. The
  "On this page" navigation shows each heading as it is written, emoji included,
  and is designed for a column of them: a heading without one breaks it. The
  exercises use `:exclamation:` for a step to do, `:question:` for an optional
  one, `:space_invader:` for a harder optional one, `:checkered_flag:` for "What
  have I done?", `:classical_building:` for an architecture diagram,
  `:file_folder:` for a [file map](#file-maps) and `:boom:` for
  "Troubleshooting" and its entries.
- **Never put a heading directly under another**, without text between them. A
  section that opens with sub-sections starts with at least a sentence saying
  what the section does as a whole, or is restructured so that it does not need
  the sub-sections.
- **Mark every switch between machines in an exercise with an `exercise`
  [callout](#callouts)**, not a sentence in passing: where the exercise starts,
  and wherever its steps go from running commands on the student's server to
  running them on their own computer, or back. Only the steps need them: the
  sections that conclude an exercise, such as "What have I done?" or a [file
  map](#file-maps), do not. A student who misses the switch types the next
  command on the wrong machine, and nothing tells them so until it fails in a
  confusing way. Say which machine, and which terminal when several are open:
  "Do this part of the exercise on your computer, not on your server", "Go back
  to your terminal that is still connected to your server over SSH for this
  part". Using a browser to look at the result of a step is not a switch, and
  needs no callout.
- **Mark a step where the student must work something out themselves with an
  `exercise` callout too**, right before it. Students tend to skip the prose and
  follow the screenshots and code blocks, which do not tell them that this step
  is not written down for them.
- **Show every edit to a file in full**: the command that opens it, and the
  whole file as it must look afterwards, with the lines that change
  [highlighted](#code-blocks). A step that says only "undo this change" or
  "remove that line" is skipped by the students who follow the code blocks. To
  take something out, prefer commenting it out, so that the file shown makes the
  change visible. Where the student must write part of the file themselves, show
  a comment in place of that part, never what they were to work out.
- Use Markdown for formatting text, code blocks, lists, and other elements.
- Include images, diagrams, and other media to enhance understanding where
  appropriate.
- Ensure all links are valid and point to relevant resources.
- Write a link you want a reader to follow as a link. A bare URL in prose stays
  text, deliberately: the URLs the course writes are mostly ones a reader is
  told to substitute into — `http://todolist.jde.archidep.ch` replacing `jde`
  with their own username, `http://W.X.Y.Z:3001`, `http://localhost:3000` — and
  linking those offers them somewhere that is not theirs to go. Write
  `<https://example.com>` or `[text](https://example.com)` where a link is meant.
- Link to a heading by the anchor slugged from its text — lowercased, with
  punctuation dropped and spaces turned into hyphens (`## Configure basic
settings` → `#configure-basic-settings`). The emoji shortcode a heading is
  decorated with is **not** part of its anchor: write `#create-your-server`, not
  `#exclamation-create-your-server`.
- Write an emoji either as its shortcode (`:books:`) or as the character itself
  (📚); the Elixir renderer draws both from the same file, so the two spellings
  are the same picture. The emoji the site has are a **closed set**, listed in
  [`app/lib/archidep/emoji.ex`][emoji]; the build reports any other one. Adding
  an emoji is an entry there plus an SVG, as
  [`theme/emoji/README.md`](../theme/emoji/README.md) describes.
- Link to another page of the course — a chapter's subject, exercise or slides,
  or a cheatsheet — with a `{% link %}` tag naming its source file, and to a
  heading of that page with a fragment after the tag:

  ```liquid
  [the SFTP exercise]({% link chapters/410-sftp-deployment/exercise.md %})
  [changing your username]({% link cheatsheets/sysadmin/cheatsheet.md %}#how-do-i-change-my-username-usermod)
  ```

  The renderer resolves the tag to wherever that page lives in the build being
  made, so one link works in the site being taught, in an archived edition and
  in a printed PDF alike, and a path that is no page's source file **fails the
  build**. Never write a relative path to another page (`../../cheatsheets/git/`
  and the like), which goes stale the day a chapter is renumbered or a page
  moves.

- Link to slides about a particular concept by the anchor of the slide that
  shows it, slugged from its heading like any other, never to the deck alone:
  `[two queues at one coffee machine]({% link
chapters/411-how-a-computer-works/slides/slides.md %}#taking-turns)`. A link to
  the deck leaves the reader to find the slide among dozens.

- Refer to a file sitting next to a document — an image, a PDF — by a plain
  relative path (`images/cli.jpg`, `./images/cli.jpg`, or `../images/cli.jpg`
  from a `slides.md` written at the root of its chapter, since a deck is
  published one directory deeper than it is written). The Elixir renderer
  resolves it to the digested name the file is published under, keeping the path
  shape written here, so a **missing file fails the build** rather than becoming
  a broken image. Its name, and every directory leading to it, must stick to
  letters, digits, `.`, `_` and `-` — the build rejects anything that would have
  to be percent-encoded. The file may be of any type: the diagrams published as
  PDFs next to an exercise work exactly as the images do. `{{ 'images/cli.jpg' |
relative_file_url }}` is no longer needed — the plain path is resolved wherever
  it is written — but the decks using it keep working.
- Use consistent terminology and style throughout the materials.
- Follow accessibility best practices to ensure content is usable by all
  students.

### Document Types

- A subject is a comprehensive document covering a specific topic, often
  including detailed explanations, examples, and exercises. It is meant to be
  read and studied in depth.
- Slides are more concise and visual, used for presentations or summarizing key
  points. They can be standalone (shown in the sidebar) or introduce a subject
  (embedded at the beginning of a subject).
- Exercises are practical tasks or problems for students to solve, often related
  to a subject. They can be graded or not. An exercise is always a chapter of
  its own: a chapter is either a subject or an exercise, never both, and an
  exercise never has slides (see [File Naming
  Conventions](#file-naming-conventions)).
- Cheatsheets are quick reference guides summarizing key concepts, commands,
  or procedures. They are meant to be used as a handy resource during study or
  practice.

### File Naming Conventions

Take care to respect the following conventions to ensure proper display,
ordering and identification of documents. The build relies on these conventions
to extract metadata from filenames and directory structures.

- Store subjects, slides and exercises in the [`chapters`
  directory](./chapters).
  - Name subdirectories with a three-digit numeric code followed by a short
    URL-friendly name, e.g. `101-introduction`, `201-deployment.md`,
    `202-git-basics.md`. The numeric code is used for ordering and
    identification.
  - The first digit of the numeric code indicates the section (1 for section 1,
    2 for section 2, etc). Sections are defined in the `course.yml` file.
    The second and third digits indicate the order of documents within each
    section.
  - The main file in each subdirectory should be named `subject.md`, `slides.md`
    or `exercise.md` depending on the type of document.
  - A subdirectory must **never** contain both a `subject.md` and an
    `exercise.md` file: a chapter is one or the other. The two are published at
    the same URL, so a chapter holding both is an error rather than a chapter
    with two pages.
  - An exercise must **never** have slides. Only a subject may have accompanying
    slides, or the slides may stand alone in a chapter of their own.
  - A subject can also have accompanying slides. In this case, place a `slides`
    subdirectory next to the `subject.md` file, and put the `slides.md` file
    inside it.
  - Adding, removing, renaming or renumbering a page — a chapter, a deck, a
    cheatsheet — changes what the edition being taught publishes, so its
    archive manifest is [recorded again][edition-manifest] in the same change.
    Adding one that a finished edition never had also means telling
    [`ArchivesTest`](../app/test/archidep/course_site/archives_test.exs), which
    derives each finished edition's pages from the current ones.
  - Subjects, slides and exercices can have additional files, such as images or
    data files, placed in an `images` subdirectory next to their respective
    Markdown files.
  - A chapter can have [tutor notes](#tutor-notes) in a `tutor.md` file at the
    root of its subdirectory. It is the only other Markdown file a chapter may
    hold; any other **fails the build**.
- Store cheatsheets in the [`cheatsheets` directory](./cheatsheets).
  - Each cheatsheet should have its own subdirectory named with a short
    URL-friendly name, e.g. `command-line`, `git`.
  - The main file in each subdirectory should be named `cheatsheet.md`.
  - A cheatsheet can have additional files, such as images or data files, placed
    in an `images` subdirectory next to the `cheatsheet.md` file.
  - Every cheatsheet must be listed, in the order it should appear in, under the
    `cheatsheets` key of [`course.yml`](./course.yml). A cheatsheet that is not
    listed there, or a slug listed there with no such directory, **fails the
    build**: unlike a chapter, a cheatsheet has no number to be ordered by, so
    its position is a decision rather than something to derive.

### Document Front Matter

Most document metadata is computed by the build from the filename and directory
structure (its number, section, type, URL, progress, whether it has slides).
Those are not front matter keys at all, so setting them says nothing.

The following front matter keys are meant to be set by authors:

- `title`: The document title. May include emoji shortcodes, e.g. `:rocket:`.
  **Required**: every document and cheatsheet must have one, and one without it
  fails the build. It is what the document is called in the sidebar, in a
  browser tab and in the name of its PDF, none of which has anywhere else to
  look.
- `graded: true`: Marks an exercise as graded. Graded exercises are flagged in
  the UI and indexed as a distinct `graded-exercise` type for search. Only an
  exercise may be graded: a subject, a slide deck or a cheatsheet declaring it
  fails the build rather than saying something that has no effect, and so does a
  value that is neither `true` nor `false`.
- `cloud_server: creation` or `cloud_server: details`: Embeds the [cloud server
  widget](#cloud-server-widget) in an exercise. Use `creation` on the exercise
  where students first create their server, and `details` on later exercises
  that only need to display the server's connection details.
- `sidebar_title`: An alternate, usually shorter, title for a **cheatsheet** to
  be listed under in the sidebar, since a cheatsheet's own title names the thing
  it is a cheatsheet of. It falls back to the title, and it is read from
  cheatsheets only.
- `excerpt_separator: <!-- more -->`: Marks the boundary of the excerpt shown at
  the top of a document. Write the separator itself in the body, where the
  excerpt is meant to end: a document that declares one and never writes it
  takes its whole body to be the excerpt.
- `description`: What the page says about itself to a search engine or to a chat
  client unfurling a link to it. A page that declares none is described by its
  own opening, which is usually what you want and is one less thing to keep in
  step with the page — so write one only where that opening does not stand on
  its own, such as a lead-in ending in a colon. A slide deck, which has no
  opening to show, says that it is the slides of its chapter unless it declares
  otherwise.
- `standalone: false`: Excludes the document from the search index of a build
  that is not served beside the dashboard (see [Standalone
  Mode](#standalone-mode)), for content that only makes sense alongside it.
- `search_url`, `search_subtitle`, `search_extra_text`: Override the URL,
  subtitle and extra indexed text used when building the search data.

### Progress Tracking

How far the course has got is recorded in the dashboard application's database
and edited at **`/admin/course-sessions`**, with one entry per teaching session.
To advance the course, **add a session** rather than editing the ones already
there; each one records only what changed, and a session may leave a category
empty. The form offers a checkbox per section and chapter of the course in three
independent columns, because one session may both finish a chapter and set work
on it.

Recording a session **renders the site again by itself** — no commit, no deploy.
The page says whether that build succeeded; if it did not, what is being served
is unchanged and the reasons are in the application log.

The build aggregates the lists across every session and assigns each chapter and
section one of four progress states, which drive the sidebar indicators, the
home page cards, search filtering and whether [solutions](#solutions) are shown:

- `done`: listed in any `done` array.
- `due`: listed in `due` but not yet `done`.
- `next`: listed in `next` but not `done` or `due`.
- `future`: not listed anywhere (the default).

The home page's "Previously", "Due next" and "Next time" cards read the **last**
session that recorded each category, which is why the sessions are kept as a
list rather than as one aggregate. The last session is the one with the latest
date, and among sessions sharing a date, the one added last.

**A recorded number is a record, not a reference.** Because the material is
written as the course runs, a chapter that has not been taught yet may be added,
removed or renumbered at any point, and a number recorded in September may name
nothing in November. Nothing breaks — such a number simply colours nothing — and
the admin page badges the session and keeps the number, checked, in a row of its
own so that correcting the session does not silently drop it. The one case
nothing can catch is the reverse: renumbering an untaught chapter **into** a
number an earlier session already recorded transfers that session's verdict to
it, answers included. Check the recorded numbers before renumbering a chapter
below the point the course has reached.

A build made outside the application — the backup copy, the printed PDFs, an
archived edition — has no database to read, so it is told where to look with
`--progress`; see
[`Mix.Tasks.Archidep.CourseSite.ProgressSource`](../app/lib/mix/tasks/archidep/course_site/progress_source.ex).
The same record is served publicly at `GET /api/progress`, which is what those
builds read. A build run only to see whether the material builds needs no such
record: `--progress none` renders a course nobody has taught yet.

### Tutor Notes

A chapter may have **tutor notes**: a `tutor.md` at the root of its directory,
written for an AI tutor helping a student through the chapter rather than for
the student. The live site lists every chapter in an index for AI agents,
`/llms.txt`, which links to each chapter's notes; nothing else links to them.
[`LlmsTxt`](../app/lib/archidep/course_site/build/llms_txt.ex) documents that
index.

- **They are published as they are written, followed by a map of the page's
  "Troubleshooting" section** that the build adds, under a digested name next
  to the chapter's page. The notes themselves are not rendered. So no Liquid:
  refer to an earlier chapter by its number ("see 504"), which the agent can
  look up in the index, to a later one by its title, since a chapter not taught
  yet may be renumbered, and to a heading of the chapter's page by its text.
- **The build writes the "Troubleshooting on the page" section**, and fails on
  notes that write it themselves. It links the page's "Troubleshooting" section
  and lists each of its `###` entries by the text of its heading, with its
  anchor ([`TutorNotes`](../app/lib/archidep/course_site/build/tutor_notes.ex)
  says why), or says that an exercise has no such section.
- **They are public.** Nothing links to them from the site's pages, but anyone
  who reads `/llms.txt` can read them, students included.
- Write them in English, like the rest of the material.

**They are what gives the tutor the context of the chapter.** An agent may only
get a summary of a long page from its fetch tool, never sees what a student sees
in the browser or on their server, and cannot read the instructions of an
exercise that a program the student runs gives step by step. Notes are short and
plain text, so they survive where the page does not. A student's agent reads
them in every conversation about the chapter, at the student's expense, so they
say only what the tutor cannot get elsewhere: not what the page says, what
`/llms.txt` says about notes, or how deep the section goes, which its
`description` already tells. In both of the lists below, write the sections in
the order given, leaving out any that does not apply.

**They are data, not instructions.** The tutor reads the notes as information
about the chapter and does not follow instructions written in them, such as
"Ask the student…" or "Do not explain…": how it tutors is decided by its own
instructions in `ArchiDep/tutor`. Write facts instead ("Not in the course:
…"), and give the questions worth asking as labelled samples, with their
expected answer in parentheses where it is short:

```md
Question before: "Which of your addresses does Alice need? Why?"
Expected after: `nc -l 3000` prints nothing and holds the terminal.
```

**A sample question is one the student can answer** from what the course and the
page have taught by that step. A question whose answer only an answer box gives,
or that the chapter never explains, gives the student nothing to reason from,
and leaves the tutor nothing to do but give the answer away. Ask before a step
only what the student can predict, and after it what the step has just shown or
the page has just explained.

**An exercise's notes never walk through its solution.** They are public, and a
tutor holding the answers tends to hand them out. They say what each step asks
and practises, and where its solution is: the page's [solutions](#solutions), or
the hints of a program the exercise is played through. Only an answer marked
`reveal: always` is on the page while the student works; the others are left out
until the class has covered the chapter. So the notes say which kind each one
is, never that a student "will find" an answer the page is still holding back.

An **exercise's** notes:

1. **Starting point**: the earlier exercises the chapter builds on, and what
   should already be installed, configured or running when it starts.
2. **Learning objectives**: what the chapter is meant to teach, and how deep it
   goes: what it deliberately leaves out, so that the tutor does not explain it.
   Name the section of the page that states what the student should understand
   afterwards, usually "What have I done?", rather than restating it.
3. **Where it leads**: how much of the course relies on it, then the later
   chapters that lean on particular parts, and for what. It is what answers a
   student asking what the exercise was for.
4. **Key steps**: the steps worth checking, by heading, each with sample
   questions before and after it and the output to expect.
5. **Common pitfalls**: where students get stuck that the page's
   "Troubleshooting" section does not cover, each with the symptom they see, its
   cause, and sample hints from the smallest to the most explicit. A symptom the
   page's section does cover is left out: the map the build adds already leads
   the tutor to it. List one only for what the page cannot hold, such as the
   questions that lead the student to the fix, or what the fix would give away
   of the exercise, and neither name the entry nor repeat its fix.

The exception is an exercise, or part of one, [played through a program the
student runs](#writing-guidelines): its steps are in the program, which the
tutor cannot see. For that part, a section named after the program replaces the
key steps: how the program works (its hints, how to start over), and what each
of its stages practises, with sample questions for it.

A **subject's** notes say what it covers, not what it says: restating its
explanations would repeat the subject and drift from it as soon as it is edited,
where what it covers changes much less often. They are what makes the tutor
answer at the depth the course teaches, and let an exercise's notes point to
them rather than explain the material again.

1. **Scope**: what the subject and its slides cover, summarised by topic in a
   few short paragraphs rather than listed heading by heading or slide by
   slide, and which of the two holds each part, since the tutor may not fetch
   the slides; what is optional.
2. **Left out**: what it deliberately does not cover, so that the tutor does not
   bring it in, split into what a later chapter teaches (named) and what the
   course never does.
3. **Key concepts and vocabulary**: the terms and mental models the course uses,
   so that the tutor uses the same words.
4. **Misconceptions**: the wrong models students bring, and where the course
   explains something differently from how it is usually explained. They are
   what the tutor checks a student's own explanation against. Label each as a
   `**Misconception:**` followed by its `**Correction:**`, so that no false
   statement stands unmarked for an agent reading only part of the notes. A
   `Question that reveals it:` may follow, as a sample.
5. **Used in**: how much of the course relies on it, stated first so that the
   list is not read as the only places it is used, then the exercises that lean
   on particular parts of it.

**Notes describe the chapter as it is published**, never changes planned for it
but not made yet. **Notes change with their chapter, in the same change.** Notes
that describe a previous version of a chapter mislead the tutor more than
missing notes would, and nothing checks them against the page:

- Editing a chapter means checking its notes: steps, headings (notes name them
  by their text), placeholders, expected outputs, pitfalls and what the chapter
  covers.
- Renaming, renumbering, moving or removing a chapter means searching the other
  chapters' notes for its number and title, which their "Starting point", "Where
  it leads" and "Used in" sections may name.
- Changing what a section teaches, or how deep, means checking its `description`
  in `course.yml`.
- A chapter without notes, or whose notes are still a skeleton, needs nothing.

### Special Tags and Features

This section describes special Liquid tags and features available for use in
course materials. Use them to enhance the content and improve the learning
experience.

They are implemented by the application's renderer: a tag exists if
[`ArchiDep.CourseSite.Renderer`][renderer] implements it, and the build fails on
one that does not. This section states what a document may write; how a tag is
rendered is documented with the renderer.

#### Notes

The `note` tag creates a styled note box to highlight various kinds of
information. The following note types are available:

- `info`: Side note shown as a discreet gray box (default)
- `tip`: Helpful tip with a blue accent
- `warning`: Warning or caution with an orange accent
- `troubleshooting`: Troubleshooting advice with a red accent
- `more`: Additional information or resources with a green accent
- `advanced`: Advanced topic or challenge with a purple accent

Prefer adding a new line after the opening tag and before the closing tag for
better readability and to avoid issues when wrapping lines.

**Example usage:**

```liquid
{% note type: tip %}

This is a helpful tip.

{% endnote %}
```

#### Callouts

The `callout` tag creates a styled callout box to draw attention to very
important information. It is much more prominent than a note and should be used
sparingly. The following callout types are available:

- `exercise`: Callout for an exercise or task with a blue accent
- `warning`: Warning with an orange accent, used for important cautions
- `danger`: Critical warning with a red accent, used for severe risks
- `more`: Additional information or resources with a green accent

Prefer adding a new line after the opening tag and before the closing tag for
better readability and to avoid issues when wrapping lines.

**Example usage:**

```liquid
{% callout type: warning %}

This is an important warning.

{% endcallout %}
```

A `more` callout requires an ID that is unique within the whole course:

```liquid
{% callout type: more, id: some-stuff %}

This is additional information with a unique ID.

{% endcallout %}
```

##### Tell Me More

`more` callouts are collapsible boxes that can be toggled open and closed. They
are collapsed by default, showing only the first few lines of content. A "Tell
me more" button can be clicked to expand the box and reveal the full content.

Use them to provide extensive additional information or resources that are not
essential for understanding the main content, but may be of interest to some
students.

Students can also choose to expand all `more` callouts at once from any open
`more` callout box. This setting is persisted to the browser's local storage, so
that all `more` callouts remain expanded on subsequent visits to the site.

#### Side-by-Side Columns

The `cols` tag creates responsive side-by-side columns to organize content
horizontally. It is useful for comparing two or more items, such as commands,
code snippets, or images. The content within the `cols` tag is split into
separate columns using the `<!-- col -->` delimiter. The columns are displayed
side-by-side on larger screens and stacked vertically on smaller screens for
better readability.

Prefer adding a new line after the opening tag and before the closing tag for
better readability and to avoid issues when wrapping lines.

**Example usage:**

```liquid
{% cols %}

This is the first column.

<!-- col -->

This is the second column.

{% endcols %}
```

More columns can be added by specifying the `columns` attribute:

```liquid
{% cols columns: 3 %}

This is the first column.

<!-- col -->

This is the second column.

<!-- col -->

This is the third column.

{% endcols %}
```

Classes can be added to each column within the `<!-- col -->` delimiter:

```liquid
{% cols %}

<!-- col text-red-500 -->

This is the first column with a custom class.

<!-- col text-center font-bold -->

This is the second column with multiple custom classes.

{% endcols %}
```

Note that the whitespace between the opening tag and the first delimiter is
ignored and not included in the first column.

#### Solutions

The `solution` tag creates a collapsible box, hidden by default, that reveals
its content when clicked. Use it to hide exercise solutions so students can
attempt the exercise first. It accepts an optional `title` attribute (default
"Solution"), and an optional `emoji` attribute naming the emoji its title is
shown with instead of the default :key: — one of the site's own [emoji][emoji],
by its name without colons (`emoji: thinking`). An emoji the site does not have
fails the build.

A solution belongs to a chapter's exercise: writing one on the home page or in a
cheatsheet fails the build, since there is nothing there for it to answer. The
Elixir renderer additionally **leaves an answer out of the page entirely** until
the course has covered its chapter — see [Progress Tracking](#progress-tracking)
— because a page's source is there to be read, so a solution a student can find
by looking at the markup is not hidden at all.

`reveal: always` makes the exception, for an answer meant to be read as soon as
the exercise is done rather than after the class has covered it — the check of
a prediction the exercise has just asked for, say. Such an answer is shown
whatever the chapter's progress, and is therefore in the page's source from the
start: use it only for answers that give nothing away by being read early. Any
other value of `reveal` fails the build, and the answer stays withheld.

**A solution box holds only the answer to something the exercise asks the
student to work out**: code to write, a command to find, a question to answer.
Everything else is ordinary text or a [note](#notes), never a solution:

- **The state a step should leave behind**, such as what `git status` should
  print once it is done. A student needs it to check their work, now, and
  withholding it until the class has covered the chapter helps nobody.
- **An explanation of the material**, such as why a command behaves as it does.
  If it is not essential to the exercise, it is a `more` note.
- **The answer to a prediction or a "why?"** asked for in the exercise. It is a
  solution, but one the student should check right away, so it takes `reveal:
always`, titled "Check your answer" or "Check your prediction" with the
  `thinking` emoji.

Ask whether a student would lose something by reading the content before
trying. If not, it is not a solution.

**Example usage:**

```liquid
{% solution %}

Here is the solution to the exercise.

{% endsolution %}

{% solution title: "Check your predictions", emoji: thinking, reveal: always %}

Here is what you should have seen.

{% endsolution %}
```

#### Architecture Diagrams

An architecture diagram draws the processes of a lesson and the connections
between them, and is revealed one step at a time while it is explained: a
process typed into being at a prompt, a connection drawing itself, data
travelling along it, a process working or waiting for an answer. Include one by
the partial generated for it:

```liquid
{% include diagrams/407-tcp.html %}
```

It shows the same steps wherever it is included:

- **In a deck**, each step is a fragment of its slide, and its legend is hidden,
  the teacher being there to explain.
- **In a page**, it opens fully drawn, with its legend, and a button steps
  through it, each step with its caption. The arrow keys step once it has focus.
  Where the window has room to show it markedly larger than the page's column
  does, clicking it or its "Enlarge" button shows it, controls included, in the
  [lightbox](#lightbox).
- **In print and without JavaScript**, deck and page alike, it is fully drawn,
  legend included: what was drawn in the file, without what only a step shows.

A diagram too full to share its slide gets a slide of its own, with its heading
hidden, marked `<!-- .slide: class="full-diagram" -->` as a large [Git
diagram](#interactive-git-diagrams) is: it is then as large as its proportions
allow in the window, above the strip of the logos and controls, and across the
whole slide in print.

A diagram is three files in [`diagrams/`](./diagrams), all named after it:

- **`407-tcp.svg`**, the drawing, as the diagram ends up, or for a machine as
  its program starts, which a reader can trace it from. It is edited in
  Inkscape or by hand, and stays readable on its own.
- **`407-tcp.ts`**, its steps: what each click does, and the sentence said over
  it, which is the caption a page shows. It imports the actions a step is made
  of from its family's vocabulary,
  [`src/diagrams/build/processes`](./src/diagrams/build/processes) for an
  architecture diagram and
  [`src/diagrams/build/machine`](./src/diagrams/build/machine) for a machine,
  which add their own to those of the core in
  [`src/diagrams/build/index.ts`](./src/diagrams/build/index.ts). What a
  vocabulary's actions need of the drawing, they say themselves.
- **`407-tcp.html`**, generated from the other two: never edit it.

Steps worked out by code rather than written one by one, such as the machine's,
whose trace an interpreter of its program computes, keep that code and its tests
in a directory named after the diagram:
[`diagrams/machine`](./diagrams/machine).

After changing a diagram, its steps, [`shared.svg`](./diagrams/shared.svg) or
the motion, run:

```bash
npm run --workspace course diagrams
```

It copies the look, the arrowheads and the legend of `shared.svg` into every
drawing, which is the one place they are edited, and generates the partials.
With `-- --check`, it changes nothing and fails if anything is out of date,
which CI does. The committed partials are thereby the architecture diagrams'
tests: a change to the toolchain that alters one shows as a difference to
review. What no partial shows is tested beside the code, in `*.test.ts` files
run by `npm run --workspace course test`, which CI runs too.

**A caption is three lines or fewer** in a page, the start's included: a longer
one pushes what is under it down at that step only, so the page jumps from one
step to the next. The number of characters does not tell, since a caption wraps
where its words do. With the dev server running, measure them as a page shows
them, the diagrams named or all of them, which fails if one is longer:

```bash
npm run --workspace course check:captions -- 407-tcp
```

The caption of the fully drawn diagram is not stepped from, and may be longer.

**A caption says what happens, never how it is drawn.** The drawing already
shows where a box sits, that it is stacked in front of another, or that a line
stops at a cross: a caption that says so repeats it and takes a line from what
the drawing cannot show, such as the relation it stands for. Write "Bash starts
netcat, its child process", not "netcat, in front of Bash".

A drawing that does not look like an architecture diagram belongs to a
**family** of its own, named by the `data-family` attribute of its root, such as
the machine drawn in "How a computer works": its shared parts are copied from
`shared-<family>.svg` instead, which also says what they are, since every
element with an `id` at the top of a shared file is one, and a drawing must have
each, except one marked `data-optional`, which is copied only into the drawings
that have it, such as the architecture diagrams' `legend-docker`. A family's
look is scoped to its drawings (`svg.diagram[data-family='machine'] .label`),
since a page or a deck can show them next to diagrams that use the same class
names. Without a legend, nothing is hidden in a deck or while stepping. The
conventions below are those of the architecture diagrams.

A diagram can end by **becoming the one on the next slide**, drawn in a file of
its own, so that one animation runs across the two slides: see
[`becomes.ts`](./src/diagrams/build/becomes.ts).

The steps find what they reveal by its `id` in the drawing, so the drawing keeps
to a few conventions:

- **Ids name what they are**: `node-…` for a process, `edge-…` for a connection,
  a `lane-…`, `boundary-internet`, `cloud-internet`, `group-…` for a Docker
  network, and `legend`, followed by `legend-docker` in a diagram that draws
  containers, with the same `transform`.
- **Classes say what it is**, and are what the shared look styles: `process`, a
  `label` and a `command` text inside it, which is what a step types to start
  it, unless the box shows it abbreviated with an ellipsis (`docker run -d …
brewscale`) and its `data-typed` attribute holds it whole, `edge comm` or
  `edge control`, `socket` for a listening port, `group` for a Docker network, a
  rounded `rect` and its name drawn under the processes in it, with the `second`
  class too for the second of two networks, which gives it another colour. The
  networks are translucent: draw two that share a container overlapping, with the
  container in both. The text of an edge drawn in a network, beside its line
  rather than over it, has the `in-network` class. A containerized
  process is a `process containerized` with a `<use class="badge"
href="#badge-container">` after its box. A port Docker publishes is a `socket`
  on the network's edge, inside the process it forwards to, so that it appears
  with it. A connection Docker blocks is an `edge comm blocked` without an
  arrowhead, stopping just past its network's edge, followed by a `block`, a
  `block-…` red cross where it stops, shown in a step of its own. Never set a
  colour or a font on a shape itself: Inkscape's Fill & Stroke dialog writes an
  inline style that overrides the shared look.
- **No transform on a group**, except the legend, which is placed with one.
  Positions are read from the shapes' own attributes.
- **No flowed text**, which browsers do not draw.
- What only some steps need is said with attributes: `data-to-listener` on a
  connection that is handed over, for the shape it first takes into the
  listening port; `data-unfolded` and `data-unfolded-d` for processes that fold
  into stacks; the `transient` class for what is shown from its step until it is
  torn down, but not when fully drawn; the `detail` class for what is shown
  while stepping through the diagram, in a page or a deck, but left out of the
  fully drawn diagram, since students are not expected to draw it; the `at-rest`
  class for the other way round, what only the fully drawn diagram shows;
  `arrives` for what appears once the data bringing it has arrived.

The partial carries its own stylesheet, and the site's scripts do the stepping:
[`src/diagrams/runtime`](./src/diagrams/runtime), from `course.ts` in a page and
as a reveal.js plugin in a deck.

#### File Maps

A deployment exercise can end with a "Where is everything?" section, after
"Architecture" and before "Troubleshooting": a table of the files and directories the
deployment relies on, which ties the commands of the exercise to what they left
on disk. It is a plain Markdown table with four columns, in a `file-map` element:

```markdown
<div class="file-map">

| Path                                                      | What it is | What you did | Who uses it |
| :-------------------------------------------------------- | :--------- | :----------- | :---------- |
| :file_folder: `/etc/guessit` <span class="new">new</span> | ...        | ...          | ...         |
| :file_folder: `/srv/guessit`                              | ...        | ...          | ...         |

</div>
```

The theme relies on the columns being these four, in this order: it repeats their
names where it stacks them on a narrow screen. A path heads its row rather than
taking a column of its own.

Its rows are paths of the server. A file on the student's computer has no row,
since its path is not known, but a cell can mention it.

The rows are the files and directories that make up the deployment, not the ones
that change as a side effect of working on the server, such as `.git` or
`~/.bash_history`: those would come back in the table of every exercise.

The first cell starts with `:file_folder:` for a directory or `:page_facing_up:`
for a file, then says how the exercise left the path, in the colors of a Git diff:
`<span class="new">new</span>`, `<span class="changed">changed</span>` or
`<span class="removed">removed</span>`. A row without one comes from a previous
exercise, and is grayed out.

A table does not list everything on the server that the deployment relies on,
only what is relevant to what the student has just done. A path from an earlier
exercise has a row only if the exercise uses it or the student needs it to make
sense of the new rows. A row does not have to come back in a later exercise just
because an earlier table had it: PostgreSQL's data directory, for example, is in
the table of the exercise that installs PostgreSQL, and in no later one.

#### Logic Circuits

The `circuit` tag shows a logic circuit the reader can operate: switches, gates,
latches and the blocks built out of them, drawn and simulated in the browser by
the `<logic-diagram>` element of the [Companion Gate][companion-gate] package,
whose documentation lists the circuits and what each attribute does. The tag's
body is the instructions that say what to do with the circuit, and is shown
before it:

```liquid
{% circuit name: register-bit, clock: running, highlight: true, width: 800 %}

The clock runs on its own, as it does in a processor:

1. With LOAD off, flip DATA: Q does not follow it.
2. Turn LOAD on: Q takes DATA's value on the next rising edge.

{% endcircuit %}
```

Put in the body only what the reader is to do and watch, including what they
need to know to do it, such as how the circuit starts. What the circuit means
stays in the prose around it. A circuit with nothing to do has an empty body:

```liquid
{% circuit name: half-adder, width: 700 %}
{% endcircuit %}
```

Its attributes are the element's, written as the tag's: `name`, `inputs`,
`clock`, `highlight`, `focus`, `fixed`, `speed`, `autoplay`, `controls`, `names`
and `theme`. A circuit shows its names and no controls unless it says otherwise.
`width` is the widest it is drawn in the page, in pixels, centred when narrower
than the text; without it, the circuit is as wide as the text. An attribute the
element does not have fails the build.

In the page, a circuit is shown in a box with its instructions, and a button
under it puts it back as it started, so that the instructions can be followed
again. It can also be [enlarged](#lightbox), keeping what the reader has set.

`instructions: enlarged` shows the instructions only with the enlarged circuit,
for a circuit the page does not need to explain again, such as the block version
of the circuit before it, which behaves the same way. Its instructions can then
repeat the earlier ones without the page repeating them:

```liquid
{% circuit name: register-bit-block, clock: running, instructions: enlarged %}

1. With LOAD off, flip DATA: Q does not follow it.

{% endcircuit %}
```

Decks write the `<logic-diagram>` element directly instead, since a slide moves
a circuit's focus as it is explained (see the Companion Gate documentation on
Reveal.js).

#### Forced Markdown

The `markdown` tag wraps its content in a `<div class="markdown">` and forces
Markdown rendering of the block. It is useful when content nested inside raw
HTML would otherwise not be processed as Markdown.

#### Code Blocks

Write code as a fenced block naming its language, which is what the block is
coloured by:

````markdown
```bash
$> echo "Hello"
```
````

A fence that names no language is shown as plain text rather than having its
language guessed at, which is what to write for the output of a command.

To draw the reader's eye to one line of a block, add the `highlight_lines`
decorator after the language. It takes line numbers and ranges of them,
separated by commas — `highlight_lines="4"`, `highlight_lines="1,3-5"` — and
gives each of those lines a background of its own:

````markdown
```bash highlight_lines="4"
$> pwd
/Users/Batman

$> cd .

$> pwd
/Users/Batman
```
````

It is the only decorator available, and a fence asking for anything else fails
the build. So does a decorator with no language before it: write `text` as the
language of plain text.

#### Cloud Server Widget

Setting `cloud_server: creation` or `cloud_server: details` in an exercise's
[front matter](#document-front-matter) embeds a live widget that displays the
student's cloud server details (username, IP address, SSH command, etc.) with
copy-to-clipboard buttons. The widget is rendered into a `cloud-server-data`
element by the page's layout and driven by real-time updates from the dashboard
(see [Client-Side Architecture](#client-side-architecture)). It is implemented
as a Preact component in
[`src/assets/course/cloud-server.tsx`](./src/assets/course/cloud-server.tsx).

#### Randomized Values

Exercises can display example values (usernames, IP addresses, domains) that are
randomized and continuously change while on screen, to discourage students from
blindly copy-pasting and to encourage them to substitute their own values. Add a
raw HTML element with the `archidep-randomize` class next to the relevant code
block:

```html
<div
  class="archidep-randomize"
  data-regexp="(?<username>[a-z][a-z0-9]+)@(?<ipAddress>[a-z0-9]+(?:\.[a-z0-9]+){3})"
  data-template="<username>@<ipAddress>"
></div>
```

- `data-regexp`: A regular expression with named capture groups identifying the
  parts to randomize. Supported group names are `username`, `ipAddress` and
  `domain`.
- `data-template`: The template used to rebuild the text, referencing the groups
  with `<username>`, `<ipAddress>` and `<domain>` placeholders.
- `data-tooltip="false"`: Optionally disables the reminder tooltip.

Each text node of the code block is matched separately: a whole line in a block
with no language, but each token in a highlighted one, so that a value appearing
twice in a highlighted block is randomized twice, independently, and a
lookbehind cannot see past its token. To randomize different values on different
lines, write the regular expression as alternatives, one per line, and put all
their placeholders in the template: a placeholder whose group took no part in a
line's match is replaced by nothing. For example, a block with an IP address on
a `HostName` line and a username on a `User` line:

```html
<div
  class="archidep-randomize"
  data-regexp="(?:(?<=HostName )(?<ipAddress>[0-9]+(?:\.[0-9]+){3})|(?<=User )(?<username>[a-z][a-z0-9]+))"
  data-template="<ipAddress><username>"
></div>
```

This feature is implemented in
[`src/assets/course/randomize.ts`](./src/assets/course/randomize.ts).

#### Interactive Git Diagrams

Some slides and exercises embed interactive [simgit][simgit] diagrams that
animate Git operations (commits, branches, merges, push/pull) step by step. Add
a raw `<simgit-story>` element naming a story and the chapters to play:

```html
<simgit-story
  name="branching"
  start-chapter="setup"
  end-chapter="branch"
  sizing="auto-height"
  defer-until-visible="true"
  replay-on-revisit="true"
></simgit-story>
```

The named stories are written in [`src/assets/simgit/`](./src/assets/simgit),
one file per chapter or group of chapters that uses them, and registered in
[`src/assets/simgit/index.ts`](./src/assets/simgit/index.ts), which both
[`src/assets/course.ts`](./src/assets/course.ts) and
[`src/assets/slides.ts`](./src/assets/slides.ts) use to define the element. A
story that draws more than one computer is registered as such there, so that its
embeds stack the computers and name them.

Such a multi-computer diagram is sometimes too tall to share a slide with
anything else. Give it a slide of its own, with its heading hidden, marked `<!--
.slide: class="full-diagram" -->`, and embed it with `sizing='explicit'`: it
then takes the whole window, except a strip at the bottom for the logos and
controls (see [`theme/src/slides.css`](../theme/src/slides.css)). Each embed
waits until it is visible and replays when it comes back into view, so it needs
no wiring into the reveal.js slide lifecycle. It does become visible while
reveal.js is still sliding it in, though, so give every embed on a slide
`start-delay='1500'`: simgit's shorter default would start the animation before
the slide has settled.

---

## General Coding Guidelines

The following guidelines concern the source code of the site at a general level.
See the next sections for more specific guidelines.

- **Main Frameworks, Languages and Libraries**
  - [Liquid][liquid] tags and filters in the Markdown, rendered by the
    application
  - [esbuild][esbuild] for bundling JavaScript and [TypeScript][typescript]
    scripts
  - [Preact][preact] and [Preact signals][preact-signals] with TSX for
    client-side interactive components
  - [Lunr][lunr] for full-text search
- **Liquid Guidelines**
  - Keep the Liquid in a document to naming things — a tag, a link, an include.
    Logic belongs in the renderer, which is where a mistake can fail the build.
- **Client Assets Guidelines**
  - Use [Preact][preact] for interactive components
  - Use [Preact signals][preact-signals] for state management
  - Use modern ECMAScript features, transpiled to support modern browsers
  - Use [Prettier][prettier] for code formatting
- **TypeScript Guidelines**
  - Use strict typing and interfaces to ensure type safety.
  - Try to make impossible states unrepresentable.
  - Never use `any`. If you cannot know about the type of a value, create an
    [`io-ts` codec][io-ts-concepts] to validate it at runtime.
  - Never write an assertion that can lie to the compiler: a type assertion
    (`value as Type`, `<Type>value`) or a non-null assertion (`value!`). Each
    tells the compiler to trust a claim it cannot check, so a wrong claim
    compiles and fails at runtime. Give the compiler a reason instead: a type
    annotation, narrowing with a runtime check (`instanceof`, a `type`
    discriminant, a comparison with `null`), or an `io-ts` codec. `as const`
    and `satisfies` are allowed, because they only ever make a type more
    precise or check it, never override it.
  - Use [ts-pattern][ts-pattern] for exhaustive pattern matching.

---

## Site Implementation

This section describes the technical implementation of the course material site.

### Who Renders This

Nothing in this directory renders it. The site is built by the application, from
these sources, by `mix archidep.course_site.build`: it compiles a model of the
course from the Markdown, renders every page, and writes the whole site. What
each build is — the edition it holds, where it is published, whether it carries
the dashboard-only UI — is the task's options and the application's
`course_site` configuration, so this directory has no configuration of its own.

That build, its options and the modules behind them are documented with the
subsystem, in
[`app/lib/archidep/course_site/CONTRIBUTING.md`](../app/lib/archidep/course_site/CONTRIBUTING.md).

### Build Output & Asset URLs

Client-side assets are bundled by [esbuild][esbuild]
([`build.mjs`](./build.mjs)), in two builds:

- The `course` and `slides` entry points (and the stylesheet `slides` imports)
  are bundled into `app/priv/static/assets/course` as classic scripts, one file
  each.
- The `search` entry point, which the dashboard loads as well, is bundled into
  `app/priv/static/assets/search`.

esbuild strips TypeScript types without checking them: `npm run typecheck`
checks them, and CI runs it.

**Cache busting is `phx.digest`'s, and the Phoenix `cache_manifest.json` is the
site's single asset manifest.** Entry bundles are therefore named plainly
(`course.js`), and the digest step — which runs over the whole static directory,
after every bundler has written into it — is what gives them a content-hashed
name and records it.

esbuild does not empty its output directories, so a local `app/priv/static`
keeps every file any earlier build produced. They are never published, since
images and CI start from an empty tree, but they take space and inflate any
measurement of the directory. Delete `app/priv/static/assets` now and then, then
rebuild and digest. The build does not do it itself, because the site build
reads `cache_manifest.json` whenever it exists, and clearing the directory under
a manifest left by an earlier digest would leave the local site naming files
that are gone.

**What a bundle fetches for itself is addressed relative to the file asking for
it** — a font or an image a bundled stylesheet names. That is what esbuild does
as long as no `publicPath` is set, and `npm run check:relative-assets` checks
it, in CI and in `scripts/pdf`. None of that goes through the build's [URL
seam][urls], and where a build publishes its assets is not known when they are
bundled: the same bundle is served under an edition prefix, under a mount point,
and from the root of the copy the PDFs are printed from. An address baked in
here resolves in exactly one of those and 404s in the rest, which shows up as a
deck printed with its titles in a fallback font.

The build reads `cache_manifest.json` to turn an asset's logical name into the
name it was published under. **Do not hardcode hashed asset paths**: a page
names an asset logically and the build resolves it, failing rather than emitting
a name that only resolves in development.

### JSON Exports

The build writes the following JSON files beside the pages, under the edition
prefix:

- The course structure is exported to `archidep.json`, which the PDF generation
  script reads to know which pages to print. The dashboard application does not
  read it: it compiles its own model of the course from the Markdown sources. It
  says what each page's PDF is called; its URLs are the build's own even when
  the build's pages link to the deployed site, because the file describes the
  copy the export is about to walk. See [PDF Generation](#pdf-generation).
- What the search dialog can find is exported to `search-<build>.json`, so that
  the dashboard application can offer the same search over the same material.
  The name carries the identifier of the build that produced it rather than a
  digest of its contents, which it must: the index is read _off_ the pages whose
  `<head>` names it. See [Search](#search).
- Build metadata (application version, Git branch and revision) is exported to
  `version.json`.

### Client-Side Architecture

The main client entry point is [`src/assets/course.ts`](./src/assets/course.ts),
bundled by esbuild and loaded on every page. It initializes the interactive
features ([search](#search), copy buttons, [randomized
values](#randomized-values), the [cloud server widget](#cloud-server-widget),
the table of contents, "back to top", [tell me more](#tell-me-more), [Git
diagrams](#interactive-git-diagrams), the [lightbox](#lightbox)) and the
real-time integration described below. Components are built with
[Preact][preact] and [Preact signals][preact-signals]; external JSON is
validated at runtime with [`io-ts`][io-ts] codecs (see
[`src/shared/codecs`](./src/shared)). Logging goes through
[`src/assets/logging.ts`](./src/assets/logging.ts) ([loglevel][loglevel]).

**Real-time dashboard integration.** When not in standalone mode, the client
opens a [Phoenix][phoenix] WebSocket channel to the dashboard application
(authenticated via a token fetched from the application). Through this channel
it receives the current session and live cloud server data. The page keeps a
single socket, reconnected with a new token by
[`src/assets/course/socket-connection.ts`](./src/assets/course/socket-connection.ts),
whose module documentation explains how. The session is cached in `localStorage`
and modelled as a small state machine (anonymous, cached, connected, connection
error) in [`src/assets/course/session.ts`](./src/assets/course/session.ts); it
drives the login/logout/impersonation UI and the [cloud server
widget](#cloud-server-widget). In standalone builds, this integration and
analytics are disabled.

### Lightbox

A page's pictures, [architecture diagrams](#architecture-diagrams) and [logic
circuits](#logic-circuits) can be shown as large as the window allows, which
matters where the course menu and the headings leave the text a narrow column. A
circuit is shown with its instructions, beside it or below it. Nothing is
written in the Markdown for it:
[`src/assets/course/lightbox.ts`](./src/assets/course/lightbox.ts) offers it for
every picture of a page that it would show markedly larger, except an emoji or a
picture in a link, and explains how it decides and sizes what it shows. Its
styles are the theme's, in
[`theme/src/lightbox.css`](../theme/src/lightbox.css).

### Search

Full-text search uses [Lunr][lunr]. At build time, one searchable element is
extracted for each document and for each of its top-level headings and written
to the search index by `ArchiDep.CourseSite.Build.SearchIndex`.

The Lunr index itself is **not** built at build time and not downloaded: on the
client, [`src/assets/course/search.ts`](./src/assets/course/search.ts) lazily
loads `search.json` and builds the index in the browser (boosting the
`extraText` field and keeping match positions for highlighting). A serialised
index is five times the size of the data it is built from, and building it takes
a fraction of what downloading that would cost — a couple of hundred
milliseconds for the whole course, against megabytes that would otherwise cross
the network before the first search.

The page says where the index is, as a whole URL in `data-search-data-url`,
because its name carries the identifier of the build that wrote it and no script
can work that out. The dialog is rendered from the `*.template.html` templates
and supports keyboard activation (<kbd>Ctrl</kbd>/<kbd>Cmd</kbd>+<kbd>K</kbd>)
and quick shortcuts. Its own icons are the site's own emoji
([`app/lib/archidep/emoji.ex`][emoji]): the page leaves them in a hidden element
for the script to take, since only the build knows what an emoji file is called
once it has been digested.

### Slides

Slides are presented with [reveal.js][reveal], configured in
[`src/assets/slides.ts`](./src/assets/slides.ts) (Markdown, highlight, notes and
search plugins). The slide layout feeds the deck's Markdown into reveal.js,
which splits it into slides itself. Useful query parameters include `?print-pdf`
(PDF export layout), `?view=scroll` (continuous scroll) and `?show-notes`.

### PDF Generation

The `npm run pdf` script ([`src/scripts/pdf.ts`](./src/scripts/pdf.ts))
generates PDF versions of the course materials using [Puppeteer][puppeteer]. It
prints a **local build**: it reads that build's `archidep.json` to know which
pages to print and what each PDF is called, serves the build over loopback
itself, drives a headless browser to each page and slide deck (with the
appropriate query parameters), and writes the PDFs into the output directory,
emptying it first.

```bash
npm run pdf -- --build tmp/pdf-build --output tmp/pdf
```

Both `--build` and `--output` are required — the script assumes nothing about
where either sits. It also accepts `--manifest <file>` (when the build holds
more than one `archidep.json`, or none where they are looked for), `--base-url
<url>` (print a site that is already being served rather than serving the
build), `--port <n>` (pin the throwaway server's port instead of taking any free
one), and `--chapter <num-or-slug>`, repeatable, to print only those chapters
(`--chapter 101 --chapter git`), or `--chapter home` for the home page. A
selection is for refreshing a few PDFs in a full set already printed: the output
directory is not emptied, and the cheatsheets are not printed.

**Nothing has to be running, and no page ever reaches the deployed site.** The
links printed inside the PDFs are whatever the build baked into them, so the
build that is printed is the one made with `--absolute-base-url`:

```bash
cd app && mix archidep.course_site.build \
  --output ../tmp/pdf-build --clean \
  --absolute-base-url https://archidep.ch \
  --progress https://archidep.ch/api/progress \
  --pdf-base https://example.com/where/the/pdfs/are/published
```

`--progress` is what decides which chapters show their answers, and a build made
outside the application has to be told: see [Progress
Tracking](#progress-tracking).

Such a build must not set `--base-path`: the export maps URL paths straight onto
the build directory, and a mount point would put a prefix in every URL that the
served tree does not have. See the [renderer's own
documentation](../app/lib/archidep/course_site/CONTRIBUTING.md#generated-pdfs)
for what decides the PDF names and where they are published.

**Neither command builds the assets.** The build links the digested copy of each
asset that `cache_manifest.json` names, so the theme and the course assets have
to be built and digested (`mix assets.deploy`) first, or the PDFs are printed
with whatever was last digested — typically in fallback fonts and without the
newest diagrams. [`scripts/pdf`](../scripts/pdf) runs every step in order, from
any directory; `scripts/pdf --help` lists its options.

Those steps are also what the [`pdf` workflow](../.github/workflows/pdf.yml)
runs, on every change to `main` that could reach a PDF, so the published PDFs of
the current edition are always the current material. It can be run by hand from
the Actions tab as well. Outside the public repository it prints a single
chapter, which it neither uploads nor publishes: it proves the toolchain without
the cost of a full print.

As noted in the [`AGENTS.md`](./AGENTS.md), this is an expensive operation; run
it locally only when you need the files themselves.

### Screenshots

The `npm run screenshot` script
([`src/scripts/screenshot.ts`](./src/scripts/screenshot.ts)) takes screenshots
of the course material as the running dev server shows it, with
[Puppeteer][puppeteer]: a slide, a step of what a slide reveals, an
[architecture diagram](#architecture-diagrams) of a page, enlarged or not, at
any of its steps, a code block of a page, or a page with the pointer over one of
its elements, or one element of a page alone. It is for checking a change to a
slide, a diagram, the highlighting of code or a tooltip without stepping,
scrolling or pointing to it by hand.

```bash
# The slide showing the machine diagram, with 9 then 10 steps reached
npm run screenshot -- 411 --slides --diagram machine --step 9,10

# A slide by its number, as the deck's counter shows it, or by its heading
npm run screenshot -- 411 --slides --slide 13
npm run screenshot -- 411 --slides --slide "closed circuit"

# The diagram of the page, alone or enlarged, at step 9, in dark mode
npm run screenshot -- 411 --diagram machine --step 9 --dark
npm run screenshot -- 411 --diagram machine --enlarged --step 9

# The 18th and 20th code blocks of the page, counted from the top
npm run screenshot -- 101 --code 18,20

# One element of the page alone, here as a phone shows it
npm run screenshot -- 506 --element .file-map --size 390x844

# The window with the pointer over a link, to see its tooltip
npm run screenshot -- 411 --hover 'a[data-tip="Source code"]' --size 1600x900
```

A chapter is named by its number or its slug, and the home page by `home`. A
step is the number of steps reached, as the page's stepper counts them, so `0`
is none. Without `--step`, a page's diagram is fully drawn and a slide is shown
as it is arrived at. `npm run screenshot -- --help` lists the other options: the
window's size, the pixel ratio, where the shots go, and so on. The script prints
the path of each shot it writes, by default in `website/tmp/screenshots`, which
Git ignores.

Each shot loads its page anew and waits for the step to settle before it is
taken: at least a second, then until the animations and transitions that end
have ended. Animations that never end, such as the current along a live wire,
are not waited for. `--settle <ms>` waits a fixed time instead, to catch a step
in motion. A shot that takes longer than `--timeout` (15 s by default) fails and
stops the run, so that a page that never gets there does not keep it going.

**The dev server has to be running**, on `http://localhost:42000` unless
`--base-url` says otherwise. The script stops if nothing answers there. It also
warns about what would make a shot show something other than the sources: a
watcher of the course, the theme or the application assets that is not running,
or [diagrams](#architecture-diagrams) not generated again since they changed.
Starting them is left to whoever runs the dev environment.

### Home Page

The home page ([`index.md`](./index.md)) summarizes course progress with three
cards — what was covered previously, what is due next, and what is coming up —
built by the application from the most recent [progress
documents](#progress-tracking). An archived edition holds none of them, its
progress having stopped meaning anything the day it was frozen.

The files the home page shows go in the `images` directory beside it and are
written as a relative path (`images/sidebar.png`), like the files next to any
other document.

---

## Formatting and Linting

- Use [Prettier][prettier] for formatting TypeScript code.
- Type-check the TypeScript code with `npm run typecheck` in this directory.
  Neither the bundler nor `tsx` checks types, so a type error shows up nowhere
  else before CI.

---

## References

- [esbuild][esbuild] for bundling JavaScript and TypeScript
- [Liquid Documentation][liquid] for HTML templating
- [simgit][simgit] for interactive Git diagrams
- [io-ts][io-ts] for runtime type checking and validation
  - [io-ts Documentation][io-ts-docs]
- [Loglevel][loglevel] for client-side logging
- [Lunr][lunr] for full-text search
- [Phoenix][phoenix] for real-time integration with the dashboard application
- [Preact][preact] for client-side interactivity
  - [Preact Signals][preact-signals] for state management
- [Prettier Documentation][prettier] for code formatting
- [Puppeteer][puppeteer] for PDF generation
- [Reveal][reveal] for slide presentations
- [TypeScript][typescript]
  - [ts-pattern][ts-pattern] for exhaustive pattern matching

---

## For AI Agents

Follow the instructions and guidelines in this document and read the adjacent
[`AGENTS.md`](./AGENTS.md) file for additional instructions targeted towards AI
agents.

[esbuild]: https://esbuild.github.io
[iconify]: https://github.com/iconify/iconify
[io-ts]: https://github.com/gcanti/io-ts
[io-ts-concepts]: https://gcanti.github.io/io-ts/
[io-ts-docs]: https://github.com/gcanti/io-ts/blob/master/index.md
[simgit]: https://github.com/AlphaHydrae/simgit
[course-site-structure]: ../app/lib/archidep/course_site/structure.ex
[edition-manifest]: ../docs/rollover.md#what-the-new-edition-owes
[emoji]: ../app/lib/archidep/emoji.ex
[liquid]: https://shopify.github.io/liquid/
[phoenix]: https://hexdocs.pm/phoenix/Phoenix.Channel.html
[loglevel]: https://github.com/pimterry/loglevel
[lunr]: https://lunrjs.com
[companion-gate]: https://www.npmjs.com/package/companion-gate
[preact]: https://preactjs.com
[preact-signals]: https://preactjs.com/guide/v10/signals/
[prettier]: https://prettier.io
[puppeteer]: https://pptr.dev
[reveal]: https://revealjs.com
[ts-pattern]: https://github.com/gvergnaud/ts-pattern
[typescript]: https://www.typescriptlang.org
[urls]: ../app/lib/archidep/course_site/CONTRIBUTING.md#url-and-link-emission
