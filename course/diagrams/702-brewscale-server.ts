// Brewscale run in a container on your server, in "Containerize a web
// application using Docker": over SSH, the Docker CLI asks the Docker daemon,
// which systemd started at boot, to run the image in the background, the daemon
// starts Brewscale on Docker's default network and publishes one of the
// server's ports for it, the CLI exits, and a browser loads the order form
// through that port. The SSH connection and the Docker CLI are only shown while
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
  teardown,
  typedInto,
  typing,
  waiting
} from '../src/diagrams/build/processes';

const COMMAND =
  'sudo docker run -d --rm --name brewscale -p 3001:3000 brewscale';
const URL = 'http://jde.archidep2.ch:3001';
const DOCKER = 'edge-docker-cli-dockerd';
const HTTP = 'edge-browser-brewscale';
const cliWaits = waiting('node-docker-cli');
const browserWaits = waiting('node-browser');

export default diagram({
  captions: {
    rest:
      'In this diagram, systemd, the init process, started the Docker daemon ' +
      'when your server booted. The daemon has started Brewscale in a ' +
      'container on Docker’s default network, <code>bridge</code>, and ' +
      'publishes its port 3000 on port 3001 of your server, where your ' +
      'browser connects.',
    start:
      'Your terminal is connected to your server over SSH. systemd, the init ' +
      'process, started the Docker daemon when the server booted. The daemon ' +
      'has the <code>brewscale</code> image you built there.'
  },
  steps: [
    step(
      'You run <code>docker run</code> with <code>sudo</code>: the Docker CLI ' +
        'connects to the Docker daemon’s local socket, which only ' +
        '<code>root</code> may use.',
      spawned('node-docker-cli', {
        shell: 'node-remote-shell',
        edge: 'edge-remote-shell-docker-cli'
      }),
      connect(DOCKER, { after: launched(COMMAND) + 0.2 })
    ),
    step(
      'The Docker CLI asks the Docker daemon to run the ' +
        '<code>brewscale</code> image in the background (<code>-d</code>), ' +
        'and waits for the answer.',
      data(DOCKER, 'run brewscale').whole(),
      cliWaits.start()
    ),
    step(
      'The Docker daemon starts Brewscale in a container on the ' +
        '<code>bridge</code> network, and publishes port 3001 of your server, ' +
        'forwarding it to Brewscale’s port 3000.',
      child('node-brewscale', 'edge-dockerd-brewscale')
    ),
    step(
      'The Docker daemon answers with the container’s ID. The Docker CLI ' +
        'exits, and its connection closes: Brewscale keeps running.',
      data(DOCKER, 'container ID', { reverse: true }).whole(),
      cliWaits.stop({ after: ARRIVED }),
      teardown(['node-docker-cli', 'edge-remote-shell-docker-cli', DOCKER], {
        after: ARRIVED
      })
    ),
    step('You open a browser on your computer.', show('node-browser')),
    step(
      `You type <code>${URL}</code> into the browser, which connects to ` +
        'port 3001 of your server. Docker forwards the connection to ' +
        'Brewscale’s port 3000.',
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
