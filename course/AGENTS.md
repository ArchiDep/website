# AGENTS.md

The main contribution guidelines for both humans and AI agents are documented in
the adjacent [`course/CONTRIBUTING.md`](./CONTRIBUTING.md) file. This document
provides additional instructions and guidelines targeted towards AI assistants
and automated agents interacting with this project.

---

## AI Assistant Instructions

- The Liquid tags in the Markdown of this directory are implemented in
  [`ArchiDep.CourseSite.Renderer`](../app/lib/archidep/course_site/CONTRIBUTING.md).
  A tag that does not exist there does not exist.
- **Keeping [tutor notes](./CONTRIBUTING.md#tutor-notes) in step with the course
  material is your responsibility** whenever you change a chapter, as that
  section describes. Update the notes in the same change rather than leaving it
  to the human, and tell the human reviewer which notes you changed and anything
  in them you could not check, such as an expected output you could not run.
  Only keep existing notes up to date: writing a chapter's notes from scratch is
  a task of its own, done when asked.
- **When you write or revise an exercise's tutor notes, go through every pitfall
  in them** and ask whether students are likely to run into it. If so, its home
  is the page's "Troubleshooting" section, where every student finds it, not only
  those with a tutor: write the entry there and remove the pitfall from the
  notes. Check the error message and the fix by running them where you can.
- **Read the TypeScript Guidelines in [General Coding
  Guidelines](./CONTRIBUTING.md#general-coding-guidelines) before writing or
  changing any TypeScript**, in this directory or its tests, and check your diff
  against them before calling the change done. They forbid constructs that
  compile without complaint, so the type checker will not catch them for you.
- **Before calling a change to a page done, check its headings** against the
  [rule](./CONTRIBUTING.md#writing-guidelines) that a heading is never directly
  under another. Reading the prose does not catch a stacked heading, since it
  reads fine: list the headings with their line numbers
  (`grep -n '^#' <file>`, ignoring the lines in code blocks) and, for every pair
  of consecutive headings, check that text separates them. A section that opens
  with sub-sections, such as a new `##` grouping several `###`, is where it
  happens.
- **Run `npm run typecheck`** ([Formatting and
  Linting](./CONTRIBUTING.md#formatting-and-linting)) after changing any
  TypeScript in this directory, and fix what it reports before calling the
  change done.
- **Run the [script tests](./CONTRIBUTING.md#exercise-scripts) yourself** when a
  change touches what they play, and report their result. If you cannot run
  one, say so instead of reporting the change as done.
- **Run `npm run check:captions -- <diagram>`** after writing or changing any
  caption of a diagram, and shorten every caption it reports before calling the
  change done: a caption [longer than three
  lines](./CONTRIBUTING.md#architecture-diagrams) makes the page jump between
  steps. Do not judge the length by eye or by counting characters, which has
  failed repeatedly; only the script measures it as a page shows it.
- **Check a slide or a diagram with the [screenshot
  script](./CONTRIBUTING.md#screenshots)** rather than writing a Puppeteer
  script of your own. The dev server and the watchers are usually already
  running: do not start them, and say so if the script warns that one is not.
  Leave the shots where it writes them, in `website/tmp/screenshots`, which you
  may write to without being asked, and link to the ones you mention by that
  path so that the human can open them in the editor. If the script cannot
  reach what you need to check, extend it rather than working around it.
