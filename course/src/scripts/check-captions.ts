// Fails if a caption shown while stepping through a diagram takes more than
// three lines in a page, as the running dev server shows it: a longer one makes
// the diagram and its controls jump from one step to the next. The captions are
// read from the generated partials, so they are checked as they are now, even
// if the site has not been rebuilt since. See "Architecture Diagrams" in
// `course/CONTRIBUTING.md`.
import { readFile, readdir } from 'node:fs/promises';
import path from 'node:path';
import { parseArgs } from 'node:util';
import puppeteer from 'puppeteer';

import { courseRoot } from './utils/constants';

const MAX_LINES = 3;

const USAGE = `Usage: npm run check:captions -- [diagram...] [options]

  [diagram...]          The diagrams to check, by name (diagrams/<name>.svg);
                        all of them without one

  --size <w>x<h>        Window size (default 1280x800)
  --base-url <url>      The dev server (default http://localhost:42000)
  --help                Show this help`;

const { values, positionals } = parseArgs({
  allowPositionals: true,
  options: {
    size: { type: 'string', default: '1280x800' },
    'base-url': { type: 'string', default: 'http://localhost:42000' },
    help: { type: 'boolean', default: false }
  }
});

if (values.help) {
  console.log(USAGE);
  process.exit(0);
}

const [width, height] = values.size.split('x').map(Number);
if (!width || !height) {
  fail(`--size must be <width>x<height>, not ${values.size}`);
}

const baseUrl = values['base-url'];
const diagramsDir = path.join(courseRoot, 'diagrams');
const names = (await readdir(diagramsDir))
  .filter(file => file.endsWith('.html'))
  .map(file => file.slice(0, -'.html'.length))
  .filter(name => positionals.length === 0 || positionals.includes(name));

for (const name of positionals) {
  if (!names.includes(name)) {
    fail(`There is no diagram named ${name}`);
  }
}

// Every caption but the one of the fully drawn diagram, which is not stepped
// from.
const captions = await Promise.all(
  names.map(async name => {
    const partial = await readFile(
      path.join(diagramsDir, `${name}.html`),
      'utf8'
    );
    return [...partial.matchAll(/<p data-caption="([^"]+)">(.*?)<\/p>/gu)]
      .filter(([, step]) => step !== 'rest')
      .map(([, step = '', html = '']) => ({ name, step, html }));
  })
);

const page = await pageWithDiagram();
const browser = await puppeteer.launch();
try {
  const tab = await browser.newPage();
  await tab.setViewport({ width, height });
  await tab.goto(new URL(page, baseUrl).toString(), {
    waitUntil: 'networkidle0'
  });

  // Each caption is put in a hidden copy of the caption a page shows under a
  // diagram, which is as wide, in the same font.
  const lines = await tab.evaluate(
    (all: { name: string; step: string; html: string }[]) => {
      const shown = document.querySelector('.diagram-figure .diagram-caption');
      if (shown === null) {
        throw new Error('The page shows no diagram caption to measure by');
      }

      const probe = shown.cloneNode(false) as HTMLElement;
      probe.style.visibility = 'hidden';
      shown.before(probe);
      const lineHeight = parseFloat(getComputedStyle(probe).lineHeight);
      const counts = all.map(caption => {
        probe.innerHTML = caption.html;
        return Math.round(probe.getBoundingClientRect().height / lineHeight);
      });
      probe.remove();
      return counts;
    },
    captions.flat()
  );

  const tooLong = captions
    .flat()
    .map((caption, index) => ({ ...caption, lines: lines[index] ?? 0 }))
    .filter(({ lines }) => lines > MAX_LINES);

  for (const { name, step, lines } of tooLong) {
    console.error(
      `${name}: the caption of step ${step} takes ${lines} lines, more than ${MAX_LINES}`
    );
  }

  if (tooLong.length === 0) {
    console.log(
      `Every caption of ${names.length} diagram(s) takes ${MAX_LINES} lines or fewer at ${values.size}`
    );
  } else {
    process.exitCode = 1;
  }
} finally {
  await browser.close();
}

/**
 * The address of a chapter's page that includes a diagram, whose caption is
 * as wide as that of any other page.
 */
async function pageWithDiagram(): Promise<string> {
  let home: string;
  try {
    home = await (
      await fetch(baseUrl, { signal: AbortSignal.timeout(5000) })
    ).text();
  } catch {
    fail(
      `Nothing answers at ${baseUrl}: start the dev server (website/scripts/app)`
    );
  }

  const edition = /href="\/(\d{4})\/course\//u.exec(home)?.[1];
  if (edition === undefined) {
    fail(`No edition linked from ${baseUrl}`);
  }

  const chaptersDir = path.join(courseRoot, 'chapters');
  const chapters = (await readdir(chaptersDir, { withFileTypes: true }))
    .filter(entry => entry.isDirectory())
    .map(entry => entry.name)
    .sort();
  for (const chapter of chapters) {
    const files = await readdir(path.join(chaptersDir, chapter));
    for (const file of files.filter(f => f.endsWith('.md'))) {
      const source = await readFile(
        path.join(chaptersDir, chapter, file),
        'utf8'
      );
      if (source.includes('{% include diagrams/')) {
        return `/${edition}/course/${chapter}/`;
      }
    }
  }

  fail('No chapter includes a diagram');
}

function fail(message: string): never {
  console.error(`${message}\n\n${USAGE}`);
  process.exit(2);
}
