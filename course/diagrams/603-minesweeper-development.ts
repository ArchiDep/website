// Minesweeper run by hand in development mode, in the graded exercise: the
// processes are those of "Deploy a web application with SFTP" when it runs
// Guess It by hand, with Minesweeper in the place of Guess It, and the
// processes development mode starts stacked behind it. The browser loads the
// home page, then the JavaScript of the page asks the API for the previous
// games.
import {
  ARRIVED,
  connect,
  data,
  diagram,
  pulse,
  show,
  spawned,
  step,
  typedInto,
  typing,
  waiting
} from '../src/diagrams/build/processes';

const SHELL = 'node-remote-shell';
const URL = 'http://W.X.Y.Z:3001';
const HTTP = 'edge-browser-minesweeper';
const DATABASE = 'edge-minesweeper-postgresql';
const browserWaits = waiting('node-browser');
const minesweeperWaits = waiting('node-minesweeper');

export default diagram({
  captions: {
    rest:
      'In this diagram, your browser talks to Minesweeper, running in ' +
      'development mode on your server. Minesweeper talks to the PostgreSQL ' +
      'database server also running on your server. You started Minesweeper ' +
      'by hand in your SSH session, in a shell running on the server. In ' +
      'development mode, it also runs a few helper processes, stacked behind ' +
      'it.',
    start:
      'Your terminal is connected to your server over SSH. PostgreSQL is ' +
      'running with Minesweeper’s database, which you migrated, and ' +
      'Minesweeper is compiled in <code>/srv/minesweeper</code>.'
  },
  steps: [
    step(
      'You run <code>mix phx.server</code>. Your shell starts Minesweeper on ' +
        'port 3001, which starts development mode helpers, stacked behind ' +
        'it, that rebuild the frontend when a file changes.',
      spawned('node-minesweeper', {
        shell: SHELL,
        edge: 'edge-remote-shell-minesweeper',
        stack: ['node-frontend-watcher', 'node-file-watcher']
      })
    ),
    step(
      'Minesweeper connects to PostgreSQL on port 5432, with the database URL ' +
        'you put in front of the command. It keeps the connection open for ' +
        'the requests to come.',
      connect(DATABASE)
    ),
    step('You open a browser on your computer.', show('node-browser')),
    step(
      'You type your server’s public IP address and port 3001 into the ' +
        'browser, which connects to Minesweeper.',
      typedInto('node-browser', URL),
      connect(HTTP, { after: typing(URL).enter + 0.2 })
    ),
    step(
      'The browser sends an HTTP request for the home page over the ' +
        'connection, and waits for the answer.',
      data(HTTP, 'GET /').whole(),
      browserWaits.start()
    ),
    step(
      'Minesweeper works, building the home page: an almost empty HTML page ' +
        'that loads the frontend.',
      pulse('node-minesweeper')
    ),
    step(
      'The page travels back to the browser, with its stylesheet and the ' +
        'JavaScript compiled from the frontend’s Elm code.',
      data(HTTP, 'HTML/CSS/JS', { reverse: true }).whole(),
      browserWaits.stop({ after: ARRIVED })
    ),
    step(
      'The browser works, displaying the page and starting the JavaScript ' +
        'code, which needs the list of previous games.',
      pulse('node-browser')
    ),
    step(
      'The JavaScript code of the page asks Minesweeper’s API for the ' +
        'previous games, without loading a new page, and waits for the answer.',
      data(HTTP, 'GET /api/games').whole(),
      browserWaits.start()
    ),
    step(
      'Minesweeper sends a query for the previous games to PostgreSQL, and ' +
        'waits for the answer.',
      data(DATABASE, 'SELECT …').whole(),
      minesweeperWaits.start()
    ),
    step('PostgreSQL works, running the query.', pulse('node-postgresql')),
    step(
      'The rows of the previous games travel back to Minesweeper.',
      data(DATABASE, 'rows', { reverse: true }).whole(),
      minesweeperWaits.stop({ after: ARRIVED })
    ),
    step(
      'Minesweeper answers with the previous games, as JSON, which travel ' +
        'back to the browser.',
      data(HTTP, 'JSON', { reverse: true }).whole(),
      browserWaits.stop({ after: ARRIVED })
    ),
    step(
      'The browser works: the JavaScript code of the page displays the ' +
        'previous games.',
      pulse('node-browser')
    )
  ]
});
