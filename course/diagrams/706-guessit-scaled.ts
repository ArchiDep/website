// Three instances of Guess It behind a load balancer, at the end of "Deploy a
// web application with Docker Compose": Compose starts what the changed file
// adds, the database staying as it is, then each reload of the page goes to the
// next instance, all of them using the same database. Everything runs on your
// computer, where that part of the exercise is done.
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
const cliWaits = waiting('node-docker-cli');
const browserWaits = waiting('node-browser');
const lbWaits = waiting('node-lb');
const appWaits = waiting('node-app-1');

// One reload of the page, which the load balancer gives to the next instance.
function reload(number: 2 | 3) {
  const proxy = `edge-lb-app-${number}`;
  const waits = waiting('node-browser');
  return [
    step(
      number === 2
        ? 'You reload the page: the browser sends the same request again.'
        : 'You reload the page once more.',
      data(HTTP, 'GET /').whole(),
      waits.start()
    ),
    step(
      number === 2
        ? 'It is the turn of instance 2: nginx connects to it, also on port ' +
            '3000, and forwards the request. Each container has its own ' +
            'network, so the ports are not in conflict.'
        : 'It is the turn of instance 3: nginx connects to it, and forwards ' +
            'the request.',
      connect(proxy),
      data(proxy, 'GET /').whole()
    ),
    step(
      `Instance ${number} gets the leaderboard from the same database as the ` +
        'others, and builds the same page.',
      connect(`edge-app-${number}-db`),
      pulse(`node-app-${number}`)
    ),
    step(
      'The page travels back to nginx.',
      data(proxy, 'HTML', { reverse: true }).whole()
    ),
    step(
      'nginx sends the page on to the browser, with the address of instance ' +
        `${number} in the <code>X-Instance</code> header.`,
      data(HTTP, 'HTML', { reverse: true }).whole(),
      waits.stop({ after: ARRIVED })
    )
  ];
}

export default diagram({
  captions: {
    rest:
      'In this diagram, the Docker daemon runs five containers on your ' +
      'computer. nginx, the load balancer, is the only one with a published ' +
      'port. It shares the requests among three instances of Guess It, which ' +
      'all listen on port 3000, each in its own container, and all use the ' +
      'same database.',
    start:
      'Docker Desktop runs the Docker daemon, and the <code>db</code> service ' +
      'is already running. You have added the <code>lb</code> service to ' +
      '<code>compose.yml</code>, and changed the <code>app</code> service.'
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
      'The Docker CLI compares the file with what is running, and asks the ' +
        'daemon only for what must change. The <code>db</code> service has not ' +
        'changed, so it keeps running.',
      data(DOCKER, 'create, start').whole(),
      cliWaits.start()
    ),
    step(
      'The daemon starts three containers of the <code>app</code> service, ' +
        'from the same image. None of them publishes a port.',
      child('node-app-1', 'edge-dockerd-app-1'),
      child('node-app-2', 'edge-dockerd-app-2'),
      child('node-app-3', 'edge-dockerd-app-3')
    ),
    step(
      'The daemon starts nginx for the <code>lb</code> service, and publishes ' +
        'port 12000 of your computer, forwarding it to nginx’s port 80.',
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
      `You type <code>${URL}</code> into the browser, which connects to port ` +
        '12000 of your computer. Docker forwards the connection to the load ' +
        'balancer.',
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
      'When it started, nginx asked Docker’s DNS server for the name ' +
        '<code>app</code>, and got the addresses of the three instances. It ' +
        'takes them in turn.',
      pulse('node-lb')
    ),
    step(
      'It is the turn of instance 1: nginx connects to it on port 3000, ' +
        'forwards the request, and waits for the answer.',
      connect('edge-lb-app-1'),
      data('edge-lb-app-1', 'GET /').whole(),
      lbWaits.start()
    ),
    step(
      'Instance 1 connects to the database by its name, <code>db</code>, and ' +
        'queries the leaderboard.',
      connect('edge-app-1-db'),
      data('edge-app-1-db', 'SELECT …').whole(),
      appWaits.start()
    ),
    step(
      'The rows of the leaderboard travel back to instance 1.',
      data('edge-app-1-db', 'rows', { reverse: true }).whole(),
      appWaits.stop({ after: ARRIVED })
    ),
    step(
      'Instance 1 builds the page, and sends it back to nginx.',
      data('edge-lb-app-1', 'HTML', { reverse: true }).whole(),
      lbWaits.stop({ after: ARRIVED })
    ),
    step(
      'nginx sends the page on to the browser, with the address of instance 1 ' +
        'in the <code>X-Instance</code> header.',
      data(HTTP, 'HTML', { reverse: true }).whole(),
      browserWaits.stop({ after: ARRIVED })
    ),
    ...reload(2),
    ...reload(3)
  ]
});
