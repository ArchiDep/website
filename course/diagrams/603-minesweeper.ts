// Minesweeper deployed in the graded exercise: the processes are those of
// "Provision a TLS certificate with Certbot and Let's Encrypt", with
// Minesweeper in the place of Guess It. The browser first loads the home page,
// then the JavaScript of the page asks the API for the previous games, over the
// same path.
import {
  ARRIVED,
  connect,
  data,
  diagram,
  pulse,
  show,
  step,
  typedInto,
  waiting
} from '../src/diagrams/build/processes';

const URL = 'https://minesweeper.jde.archidep2.ch';
const HTTPS = 'edge-browser-nginx';
const PROXY = 'edge-nginx-minesweeper';
const DATABASE = 'edge-minesweeper-postgresql';
const browserWaits = waiting('node-browser');
const nginxWaits = waiting('node-nginx');
const minesweeperWaits = waiting('node-minesweeper');

export default diagram({
  captions: {
    rest:
      'In this diagram, a browser reaches Minesweeper over HTTPS, at ' +
      '<code>https://minesweeper.jde.archidep2.ch</code>. nginx listens on ' +
      'port 443 and forwards each request to Minesweeper, on port 4000 of the ' +
      'loopback address, over plain HTTP. systemd, the init process, started ' +
      'all three when the server booted.',
    start:
      'systemd started PostgreSQL, Minesweeper and nginx at boot. ' +
      'Minesweeper connected to PostgreSQL, and listens on port 4000. nginx ' +
      'listens on port 443, and on port 80 to redirect to HTTPS.'
  },
  steps: [
    step('Someone opens a browser on their computer.', show('node-browser')),
    step(
      'They type Minesweeper’s address into the browser, starting with ' +
        '<code>https://</code>. The browser looks up ' +
        '<code>minesweeper.jde.archidep2.ch</code> in the DNS, which answers ' +
        'with your server’s public IP address.',
      typedInto('node-browser', URL)
    ),
    step(
      'The browser connects to port 443, the default port of HTTPS, where ' +
        'nginx listens. The connection is encrypted with the certificate ' +
        'nginx holds.',
      connect(HTTPS)
    ),
    step(
      'The browser sends an HTTP request for the home page over the ' +
        'connection, and waits for the answer.',
      data(HTTPS, 'GET /').whole(),
      browserWaits.start()
    ),
    step(
      'nginx works: it decrypts the request, and picks the configuration ' +
        'whose <code>server_name</code> is the name in the <code>Host</code> ' +
        'header. That configuration says to proxy the request to ' +
        '<code>http://127.0.0.1:4000</code>.',
      pulse('node-nginx')
    ),
    step(
      'nginx connects to Minesweeper on port 4000, at ' +
        '<code>127.0.0.1</code>, the server’s own loopback address.',
      connect(PROXY)
    ),
    step(
      'nginx sends the request on to Minesweeper, in plain HTTP, and waits ' +
        'for the answer.',
      data(PROXY, 'GET /').whole(),
      nginxWaits.start()
    ),
    step(
      'Minesweeper works: the Erlang virtual machine runs its compiled Elixir ' +
        'code, which builds the home page, an almost empty HTML page that ' +
        'loads the frontend.',
      pulse('node-minesweeper')
    ),
    step(
      'The page travels back to nginx, in plain HTTP, over the connection ' +
        'nginx opened, with its stylesheet and the JavaScript compiled from ' +
        'the frontend’s Elm code.',
      data(PROXY, 'HTML/CSS/JS', { reverse: true }).whole(),
      nginxWaits.stop({ after: ARRIVED })
    ),
    step(
      'nginx encrypts the page and sends it on to the browser, over the ' +
        'browser’s connection.',
      data(HTTPS, 'HTML/CSS/JS', { reverse: true }).whole(),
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
      data(HTTPS, 'GET /api/games').whole(),
      browserWaits.start()
    ),
    step(
      'nginx forwards the request to Minesweeper, as it did for the page, and ' +
        'waits for the answer.',
      data(PROXY, 'GET /api/games').whole(),
      nginxWaits.start()
    ),
    step(
      'Minesweeper sends a query for the previous games to PostgreSQL, over ' +
        'the connection it opened when it started, and waits for the answer.',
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
        'back to nginx.',
      data(PROXY, 'JSON', { reverse: true }).whole(),
      nginxWaits.stop({ after: ARRIVED })
    ),
    step(
      'nginx encrypts the answer and sends it on to the browser.',
      data(HTTPS, 'JSON', { reverse: true }).whole(),
      browserWaits.stop({ after: ARRIVED })
    ),
    step(
      'The browser works: the JavaScript code of the page displays the ' +
        'previous games.',
      pulse('node-browser')
    )
  ]
});
