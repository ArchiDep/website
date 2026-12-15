// Guess It and its database run on your server in "Deploy a web application
// with Docker Compose": over SSH, the Docker CLI asks the Docker daemon for what
// the Compose file describes, the daemon creates a network and starts the two
// containers in it, and a browser loads the home page through the server's own
// nginx, which forwards the request to the port Docker publishes. The SSH
// connection and the Docker CLI are only shown while stepping, since the fully
// drawn diagram is what keeps running.
import {
  ARRIVED,
  child,
  connect,
  data,
  diagram,
  launched,
  pulse,
  show,
  spawned,
  step,
  teardown,
  typedInto,
  waiting
} from '../src/diagrams/build/processes';

const COMMAND = 'sudo docker compose up --build --detach';
const URL = 'http://guessit-docker.jde.archidep2.ch';
const DOCKER = 'edge-docker-cli-dockerd';
const HTTP = 'edge-browser-nginx';
const PROXY = 'edge-nginx-app';
const DATABASE = 'edge-app-db';
const cliWaits = waiting('node-docker-cli');
const browserWaits = waiting('node-browser');
const nginxWaits = waiting('node-nginx');
const appWaits = waiting('node-app');

export default diagram({
  captions: {
    rest:
      'In this diagram, systemd, the init process, started nginx and the ' +
      'Docker daemon when your server booted. The daemon runs the two services ' +
      'of your Compose file, each in its own container, on the network Compose ' +
      'created for them. Only the port of Guess It is published, as port 12000 ' +
      'of your server. The Guess It and the PostgreSQL that systemd runs are ' +
      'not shown.',
    start:
      'Your terminal is connected to your server over SSH. systemd, the init ' +
      'process, started nginx and the Docker daemon when the server booted. ' +
      'You have cloned your repository and created the <code>.env</code> file.'
  },
  steps: [
    step(
      'You run <code>docker compose up</code> with <code>sudo</code>: the ' +
        'Docker CLI reads <code>compose.yml</code> and <code>.env</code>, and ' +
        'connects to the Docker daemon’s local socket.',
      spawned('node-docker-cli', {
        shell: 'node-remote-shell',
        edge: 'edge-remote-shell-docker-cli'
      }),
      connect(DOCKER, { after: launched(COMMAND) + 0.2 })
    ),
    step(
      'Nothing of what the file describes exists yet. The Docker CLI asks the ' +
        'daemon to build the image of <code>app</code>, then to create the ' +
        'rest, and waits.',
      data(DOCKER, 'build, create, start').whole(),
      cliWaits.start()
    ),
    step(
      'The Docker daemon creates the network of the project, named after it: ' +
        '<code>guessit-docker_default</code>. It also creates the ' +
        '<code>db-data</code> volume.',
      show('group-compose-network')
    ),
    step(
      'The daemon starts the <code>db</code> service first, since ' +
        '<code>app</code> depends on it. PostgreSQL finds an empty volume: it ' +
        'creates the user and the database, and runs <code>init.sql</code>.',
      child('node-db', 'edge-dockerd-db')
    ),
    step(
      'The daemon starts the <code>app</code> service, and publishes port ' +
        '12000 of your server, forwarding it to port 3000 of the container.',
      child('node-app', 'edge-dockerd-app')
    ),
    step(
      'The Docker daemon answers that everything is started. The Docker CLI ' +
        'exits because of <code>--detach</code>: the containers keep running.',
      data(DOCKER, 'started', { reverse: true }).whole(),
      cliWaits.stop({ after: ARRIVED }),
      teardown(['node-docker-cli', 'edge-remote-shell-docker-cli', DOCKER], {
        after: ARRIVED
      })
    ),
    step(
      'You configure nginx for the new site and reload it. Then you open a ' +
        'browser on your computer.',
      show('node-browser')
    ),
    step(
      'You type the address of the new site into the browser, which connects ' +
        'to port 80 of your server, where nginx listens.',
      typedInto('node-browser', URL),
      connect(HTTP, { after: launched(URL, { edge: false }) + 0.2 })
    ),
    step(
      'The browser sends an HTTP request for the home page, and waits for the ' +
        'answer.',
      data(HTTP, 'GET /').whole(),
      browserWaits.start()
    ),
    step(
      'nginx works: the name in the <code>Host</code> header is that of your ' +
        'new site, whose configuration proxies the request to ' +
        '<code>http://127.0.0.1:12000</code>.',
      pulse('node-nginx')
    ),
    step(
      'nginx connects to port 12000 of your server. Docker forwards the ' +
        'connection to port 3000 of the container of Guess It.',
      connect(PROXY)
    ),
    step(
      'nginx sends the request on to Guess It, and waits for the answer.',
      data(PROXY, 'GET /').whole(),
      nginxWaits.start()
    ),
    step(
      'Guess It needs the leaderboard. It connects to the host ' +
        '<code>db</code> of its <code>DATABASE_URL</code>: on this network, ' +
        'that name is the address of the PostgreSQL container.',
      connect(DATABASE)
    ),
    step(
      'Guess It sends its query to PostgreSQL, and waits for the answer.',
      data(DATABASE, 'SELECT …').whole(),
      appWaits.start()
    ),
    step(
      'The rows of the leaderboard travel back to Guess It.',
      data(DATABASE, 'rows', { reverse: true }).whole(),
      appWaits.stop({ after: ARRIVED })
    ),
    step(
      'Guess It builds the page from the rows, and sends it back to nginx.',
      data(PROXY, 'HTML', { reverse: true }).whole(),
      nginxWaits.stop({ after: ARRIVED })
    ),
    step(
      'nginx sends the page on to the browser, which displays it.',
      data(HTTP, 'HTML', { reverse: true }).whole(),
      browserWaits.stop({ after: ARRIVED })
    )
  ]
});
