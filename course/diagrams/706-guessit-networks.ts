// The scaled Guess It with its two isolated networks, at the end of "Deploy a
// web application with Docker Compose": Compose creates one network for the
// load balancer and the application, and one for the application and the
// database, and a request crosses both through the only service in both. The
// load balancing itself is what the diagram before it is about.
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

const COMMAND = 'docker compose up --detach';
const URL = 'http://localhost:12000';
const DOCKER = 'edge-docker-cli-dockerd';
const HTTP = 'edge-browser-lb';
const PROXY = 'edge-lb-app-1';
const DATABASE = 'edge-app-1-db';
const cliWaits = waiting('node-docker-cli');
const browserWaits = waiting('node-browser');
const lbWaits = waiting('node-lb');
const appWaits = waiting('node-app-1');

export default diagram({
  captions: {
    rest:
      'In this diagram, the load balancer is only in the ' +
      '<code>guessit-docker_front</code> network, and the database only in ' +
      '<code>guessit-docker_back</code>. The three instances of Guess It are in ' +
      'both, so they are the only containers that can reach the database.',
    start:
      'Docker Desktop runs the Docker daemon. You have declared two networks ' +
      'in <code>compose.yml</code>, and said which services join each one. The ' +
      'containers that were running are not shown: all of them will be ' +
      'replaced.'
  },
  steps: [
    step(
      'You run <code>docker compose up</code>: the Docker CLI reads ' +
        '<code>compose.yml</code>, and connects to the Docker daemon’s local ' +
        'socket.',
      spawned('node-docker-cli', {
        shell: 'node-shell',
        edge: 'edge-shell-docker-cli'
      }),
      connect(DOCKER, { after: launched(COMMAND) + 0.2 })
    ),
    step(
      'The networks of every service have changed, so the Docker CLI asks the ' +
        'daemon to create the two networks and to replace all the containers.',
      data(DOCKER, 'create, start').whole(),
      cliWaits.start()
    ),
    step(
      'The daemon creates the two networks. Docker blocks the traffic between ' +
        'them.',
      show('group-front-network', 'group-back-network')
    ),
    step(
      'The daemon starts PostgreSQL in the <code>back</code> network only. Its ' +
        'data is still there, in the <code>db-data</code> volume.',
      child('node-db', 'edge-dockerd-db')
    ),
    step(
      'The daemon starts the three instances of Guess It, and connects each ' +
        'one to both networks.',
      child('node-app-1', 'edge-dockerd-app-1'),
      child('node-app-2', 'edge-dockerd-app-2'),
      child('node-app-3', 'edge-dockerd-app-3')
    ),
    step(
      'The daemon starts nginx, the load balancer, in the <code>front</code> ' +
        'network only, and publishes its port 80 as port 12000 of your ' +
        'computer.',
      child('node-lb', 'edge-dockerd-lb')
    ),
    step(
      'The Docker daemon answers that everything is started. The Docker CLI ' +
        'exits, and the containers keep running.',
      data(DOCKER, 'started', { reverse: true }).whole(),
      cliWaits.stop({ after: ARRIVED }),
      teardown(['node-docker-cli', 'edge-shell-docker-cli', DOCKER], {
        after: ARRIVED
      })
    ),
    step('You open a browser.', show('node-browser')),
    step(
      `You type <code>${URL}</code> into the browser, which connects to the ` +
        'load balancer through the published port.',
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
      'nginx forwards the request to instance 1 of Guess It, which it reaches ' +
        'through the <code>front</code> network.',
      connect(PROXY),
      data(PROXY, 'GET /').whole(),
      lbWaits.start()
    ),
    step(
      'Instance 1 queries the leaderboard from PostgreSQL, which it reaches ' +
        'through the other network, <code>back</code>.',
      connect(DATABASE),
      data(DATABASE, 'SELECT …').whole(),
      appWaits.start()
    ),
    step(
      'The rows of the leaderboard travel back to instance 1.',
      data(DATABASE, 'rows', { reverse: true }).whole(),
      appWaits.stop({ after: ARRIVED })
    ),
    step(
      'Instance 1 builds the page, and sends it back to nginx.',
      data(PROXY, 'HTML', { reverse: true }).whole(),
      lbWaits.stop({ after: ARRIVED })
    ),
    step(
      'nginx sends the page on to the browser.',
      data(HTTP, 'HTML', { reverse: true }).whole(),
      browserWaits.stop({ after: ARRIVED })
    ),
    step(
      'The next requests go to the other instances, in turn. They use the ' +
        'same two networks and the same database.',
      connect('edge-lb-app-2'),
      connect('edge-lb-app-3'),
      connect('edge-app-2-db', { after: 1 }),
      connect('edge-app-3-db', { after: 1 })
    ),
    step(
      'If an attacker took control of nginx and looked for <code>db</code>, ' +
        'they would not even find its address: Docker’s DNS server only knows ' +
        'the names of the containers in the same networks.',
      pulse('node-lb')
    )
  ]
});
