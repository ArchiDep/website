// Everything deployed so far on a student's cloud server, shown on the home
// page: one nginx listens on port 443 for the sites served over HTTPS and on
// port 80 for Revprod, which has no certificate, and hands each request to the
// process of the site named in its Host header, or answers it itself with the
// clock's files. A second deployment of Brewscale runs in a container, whose
// port Docker publishes without going through nginx. The steps follow one
// request per site, from the browser to the process that answers it. Brewscale
// 1 answers the request to Brewscale, and Revprod's landing page the request to
// Revprod's home page, so the connections to the other Brewscale processes and
// to Revprod's backend are only in the fully drawn diagram. Minesweeper's
// request is the one its page makes to the API for the previous games, the one
// that reaches PostgreSQL, over the connection Minesweeper opened when it
// started.
import {
  ARRIVED,
  connect,
  data,
  diagram,
  pulse,
  show,
  step,
  waiting
} from '../src/diagrams/build/processes';

const CLOCK = 'edge-browser-clock';
const GUESSIT = 'edge-browser-guessit';
const BREWSCALE = 'edge-browser-brewscale';
const GUESSIT_PROXY = 'edge-nginx-guessit';
const DATABASE = 'edge-guessit-postgresql';
const BREWSCALE_PROXY = 'edge-nginx-brewscale-1';
const MINESWEEPER = 'edge-browser-minesweeper';
const MINESWEEPER_PROXY = 'edge-nginx-minesweeper';
const MINESWEEPER_DATABASE = 'edge-minesweeper-postgresql';
const REVPROD = 'edge-browser-revprod';
const REVPROD_PROXY = 'edge-nginx-revprod-landing';
const CONTAINER = 'edge-browser-brewscale-container';

// Who waits for an answer, each time anew.
const browserWaitsForClock = waiting('node-browser');
const browserWaitsForGuessit = waiting('node-browser');
const nginxWaitsForGuessit = waiting('node-nginx');
const guessitWaits = waiting('node-guessit');
const browserWaitsForBrewscale = waiting('node-browser');
const nginxWaitsForBrewscale = waiting('node-nginx');
const browserWaitsForMinesweeper = waiting('node-browser');
const nginxWaitsForMinesweeper = waiting('node-nginx');
const minesweeperWaits = waiting('node-minesweeper');
const browserWaitsForRevprod = waiting('node-browser');
const nginxWaitsForRevprod = waiting('node-nginx');
const browserWaitsForContainer = waiting('node-browser');

export default diagram({
  captions: {
    rest:
      'This diagram shows all the exercises deployed on your cloud server so ' +
      'far.',
    start:
      'systemd started your services, and the Docker daemon the containerized ' +
      'Brewscale. nginx listens on port 443 for HTTPS, and on port 80 for ' +
      'Revprod and redirections to HTTPS. Your DNS records point to your server.'
  },
  steps: [
    step('Someone opens a browser on their computer.', show('node-browser')),
    step(
      'The browser asks for <code>https://clock.jde.archidep2.ch</code>. It ' +
        'connects to port 443, the default port of HTTPS, at your server’s ' +
        'public IP address, where nginx listens, and sends its request, ' +
        'encrypted, with that name in the <code>Host</code> header.',
      connect(CLOCK),
      data(CLOCK, 'GET /').whole(),
      browserWaitsForClock.start()
    ),
    step(
      'nginx decrypts the request, picks the clock’s configuration by its ' +
        '<code>server_name</code>, and reads its files from ' +
        '<code>/srv/clock</code>: the clock has no process of its own. nginx ' +
        'sends them back encrypted.',
      pulse('node-nginx'),
      data(CLOCK, 'index.html', { reverse: true }).whole(),
      browserWaitsForClock.stop({ after: ARRIVED })
    ),
    step(
      'The browser asks for <code>https://guessit.jde.archidep2.ch</code>. ' +
        'The request reaches the same nginx on the same port 443, with another ' +
        'name in the <code>Host</code> header.',
      connect(GUESSIT),
      data(GUESSIT, 'GET /').whole(),
      browserWaitsForGuessit.start()
    ),
    step(
      'nginx picks the configuration of Guess It, which proxies the request ' +
        'to <code>http://127.0.0.1:3000</code>. nginx connects to Guess It on ' +
        'port 3000, and forwards the request.',
      connect(GUESSIT_PROXY),
      data(GUESSIT_PROXY, 'GET /').whole(),
      nginxWaitsForGuessit.start()
    ),
    step(
      'Guess It connects to PostgreSQL on port 5432, and queries the ' +
        'leaderboard.',
      connect(DATABASE),
      data(DATABASE, 'SELECT …').whole(),
      guessitWaits.start()
    ),
    step(
      'The rows of the leaderboard travel back to Guess It.',
      data(DATABASE, 'rows', { reverse: true }).whole(),
      guessitWaits.stop({ after: ARRIVED })
    ),
    step(
      'Guess It builds the HTML page from the rows, and sends it back to ' +
        'nginx.',
      data(GUESSIT_PROXY, 'HTML', { reverse: true }).whole(),
      nginxWaitsForGuessit.stop({ after: ARRIVED })
    ),
    step(
      'nginx sends the page of Guess It on to the browser.',
      data(GUESSIT, 'HTML', { reverse: true }).whole(),
      browserWaitsForGuessit.stop({ after: ARRIVED })
    ),
    step(
      'The browser asks for <code>https://brewscale.jde.archidep2.ch</code>, ' +
        'again from the same nginx on the same port 443.',
      connect(BREWSCALE),
      data(BREWSCALE, 'GET /').whole(),
      browserWaitsForBrewscale.start()
    ),
    step(
      'nginx picks the configuration of Brewscale, which proxies the request ' +
        'to its upstream of three Brewscale processes. It is the turn of ' +
        'Brewscale 1: nginx connects to it on port 4201, and forwards the ' +
        'request.',
      connect(BREWSCALE_PROXY),
      data(BREWSCALE_PROXY, 'GET /').whole(),
      nginxWaitsForBrewscale.start()
    ),
    step(
      'Brewscale 1 builds its home page, and sends it back to nginx.',
      data(BREWSCALE_PROXY, 'HTML', { reverse: true }).whole(),
      nginxWaitsForBrewscale.stop({ after: ARRIVED })
    ),
    step(
      'nginx sends the page of Brewscale on to the browser.',
      data(BREWSCALE, 'HTML', { reverse: true }).whole(),
      browserWaitsForBrewscale.stop({ after: ARRIVED })
    ),
    step(
      'The page of Minesweeper, open in the browser, asks its API for the ' +
        'previous games, at <code>https://minesweeper.jde.archidep2.ch</code>, ' +
        'again from the same nginx on the same port 443.',
      connect(MINESWEEPER),
      data(MINESWEEPER, 'GET /api/games').whole(),
      browserWaitsForMinesweeper.start()
    ),
    step(
      'nginx picks the configuration of Minesweeper, which proxies the ' +
        'request to <code>http://127.0.0.1:4000</code>. nginx connects to ' +
        'Minesweeper on port 4000, and forwards the request.',
      connect(MINESWEEPER_PROXY),
      data(MINESWEEPER_PROXY, 'GET /api/games').whole(),
      nginxWaitsForMinesweeper.start()
    ),
    step(
      'Minesweeper queries PostgreSQL for the previous games, over the ' +
        'connection it opened when it started.',
      data(MINESWEEPER_DATABASE, 'SELECT …').whole(),
      minesweeperWaits.start()
    ),
    step(
      'The rows of the previous games travel back to Minesweeper.',
      data(MINESWEEPER_DATABASE, 'rows', { reverse: true }).whole(),
      minesweeperWaits.stop({ after: ARRIVED })
    ),
    step(
      'Minesweeper answers with the previous games, as JSON, which travel ' +
        'back to nginx.',
      data(MINESWEEPER_PROXY, 'JSON', { reverse: true }).whole(),
      nginxWaitsForMinesweeper.stop({ after: ARRIVED })
    ),
    step(
      'nginx sends the previous games on to the browser.',
      data(MINESWEEPER, 'JSON', { reverse: true }).whole(),
      browserWaitsForMinesweeper.stop({ after: ARRIVED })
    ),
    step(
      'The browser asks for <code>http://revprod.jde.archidep2.ch</code>, ' +
        'which has no certificate: it connects to port 80, the default port ' +
        'of HTTP, where the same nginx listens, and sends its request ' +
        'unencrypted.',
      connect(REVPROD),
      data(REVPROD, 'GET /').whole(),
      browserWaitsForRevprod.start()
    ),
    step(
      'nginx picks the configuration of Revprod, which proxies the home page ' +
        'to Revprod’s landing page. nginx connects to the landing page on ' +
        'port 4300, and forwards the request.',
      connect(REVPROD_PROXY),
      data(REVPROD_PROXY, 'GET /').whole(),
      nginxWaitsForRevprod.start()
    ),
    step(
      'Revprod’s landing page builds the home page, and sends it back to ' +
        'nginx.',
      data(REVPROD_PROXY, 'HTML', { reverse: true }).whole(),
      nginxWaitsForRevprod.stop({ after: ARRIVED })
    ),
    step(
      'nginx sends the home page of Revprod on to the browser. Five sites, ' +
        'one nginx: the name in the <code>Host</code> header is what told them ' +
        'apart.',
      data(REVPROD, 'HTML', { reverse: true }).whole(),
      browserWaitsForRevprod.stop({ after: ARRIVED })
    ),
    step(
      'The browser asks for <code>http://jde.archidep2.ch:3001</code>. It ' +
        'connects to port 3001 of your server, which Docker publishes, not to ' +
        'nginx. Docker forwards the connection to port 3000 of the container.',
      connect(CONTAINER),
      data(CONTAINER, 'GET /').whole(),
      browserWaitsForContainer.start()
    ),
    step(
      'The containerized Brewscale builds its home page, and sends it ' +
        'straight back to the browser.',
      data(CONTAINER, 'HTML', { reverse: true }).whole(),
      browserWaitsForContainer.stop({ after: ARRIVED })
    )
  ]
});
