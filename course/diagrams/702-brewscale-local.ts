// Brewscale run in a container on your computer, in "Containerize a web
// application using Docker": the Docker CLI asks the Docker daemon to run the
// image, the daemon starts Brewscale on Docker's default network and publishes
// one of your computer's ports for it, and a browser loads the order form
// through that port. The terminal and the Docker CLI are only shown while
// stepping, since the fully drawn diagram is what keeps running.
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
  typedInto,
  typing,
  waiting
} from '../src/diagrams/build/processes';

const COMMAND = 'docker run -p 8080:3000 brewscale';
const URL = 'http://localhost:8080';
const DOCKER = 'edge-docker-cli-dockerd';
const HTTP = 'edge-browser-brewscale';
const browserWaits = waiting('node-browser');

export default diagram({
  captions: {
    rest:
      'In this diagram, the Docker daemon has started Brewscale in a ' +
      'container, on Docker’s default network, <code>bridge</code>. Brewscale ' +
      'listens on port 3000 inside its container, and Docker publishes it on ' +
      'port 8080 of your computer, where your browser connects.',
    start:
      'Your terminal is open on your computer, with a shell. Docker Desktop ' +
      'runs the Docker daemon, which manages containers and has the ' +
      '<code>brewscale</code> image you built.'
  },
  steps: [
    step(
      `You run <code>${COMMAND}</code>. The Docker CLI connects to the ` +
        'Docker daemon’s local socket.',
      spawned('node-docker-cli', {
        shell: 'node-shell',
        edge: 'edge-shell-docker-cli'
      }),
      connect(DOCKER, { after: launched(COMMAND) + 0.2 })
    ),
    step(
      'The Docker CLI does not run Brewscale itself: it asks the Docker ' +
        'daemon to run the <code>brewscale</code> image.',
      data(DOCKER, 'run brewscale').whole()
    ),
    step(
      'The Docker daemon starts Brewscale in a container on the ' +
        '<code>bridge</code> network. Brewscale listens on port 3000, and ' +
        'Docker publishes port 8080 of your computer, forwarding it there.',
      child('node-brewscale', 'edge-dockerd-brewscale')
    ),
    step(
      'The Docker CLI stays connected: the Docker daemon sends it ' +
        'Brewscale’s output, which it prints in your terminal.',
      data(DOCKER, 'output', { reverse: true }).whole()
    ),
    step('You open a browser on your computer.', show('node-browser')),
    step(
      'You type <code>http://localhost:8080</code> into the browser, which ' +
        'connects to port 8080 of your computer. Docker forwards the ' +
        'connection to port 3000 in the container, where Brewscale listens.',
      typedInto('node-browser', URL),
      connect(HTTP, { after: typing(URL).enter + 0.2 })
    ),
    step(
      'The browser sends an HTTP request for the order form over the ' +
        'connection, and waits for the answer.',
      data(HTTP, 'GET /').whole(),
      browserWaits.start()
    ),
    step('Brewscale works, building the order form.', pulse('node-brewscale')),
    step(
      'The order form travels back to the browser, which displays it.',
      data(HTTP, 'HTML', { reverse: true }).whole(),
      browserWaits.stop({ after: ARRIVED })
    )
  ]
});
