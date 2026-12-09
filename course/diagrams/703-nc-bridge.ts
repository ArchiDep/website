// Two containers on Docker's default network, in "Docker Isolation": in two
// terminals, the Docker CLI asks the Docker daemon to run Bash in a container,
// and stays attached to it; netcat is started in each Bash, one listening, the
// other connecting to it by its address on the network, and they exchange a
// line each way, as in "TCP". The terminals and the Docker CLIs are only shown
// while stepping, since the fully drawn diagram is what keeps running in
// Docker.
import {
  ARRIVED,
  child,
  connect,
  data,
  diagram,
  launched,
  spawned,
  step
} from '../src/diagrams/build/processes';

const SERVER_COMMAND =
  'docker run --name nc-server --rm -it isolation-demo bash';
const CLIENT_COMMAND =
  'docker run --name nc-client --rm -it isolation-demo bash';
const CONNECT_COMMAND = 'nc 172.17.0.2 3000';
const SERVER_DOCKER = 'edge-docker-cli-1-dockerd';
const CLIENT_DOCKER = 'edge-docker-cli-2-dockerd';
const CONNECTION = 'edge-client-nc-server-nc';
const hello = data(CONNECTION, 'Hello');
const world = data(CONNECTION, 'World', { reverse: true });

export default diagram({
  captions: {
    rest:
      'In this diagram, the Docker daemon runs two containers on the default ' +
      '<code>bridge</code> network, each running Bash and netcat. The netcat ' +
      'of <code>nc-client</code> is connected to that of ' +
      '<code>nc-server</code>, which listens on port 3000.',
    start:
      'Docker Desktop runs the Docker daemon, with the ' +
      '<code>isolation-demo</code> image you built. Two terminals are open on ' +
      'your computer.'
  },
  steps: [
    step(
      'In your first terminal, you run <code>docker run</code> for the ' +
        '<code>nc-server</code> container. The Docker CLI connects to the ' +
        'Docker daemon’s local socket.',
      spawned('node-docker-cli-1', {
        shell: 'node-shell-1',
        edge: 'edge-shell-1-docker-cli-1'
      }),
      connect(SERVER_DOCKER, { after: launched(SERVER_COMMAND) + 0.2 })
    ),
    step(
      'The Docker daemon runs Bash in the <code>nc-server</code> container, ' +
        'on the <code>bridge</code> network. The Docker CLI stays attached: ' +
        'what you type goes to Bash.',
      data(SERVER_DOCKER, 'run bash').whole(),
      child('node-server-bash', 'edge-dockerd-server-bash', { after: ARRIVED })
    ),
    step(
      'You type <code>nc -l 3000</code>: Bash starts netcat, its child process, ' +
        'in the container, listening on port 3000.',
      spawned('node-server-nc', { shell: 'node-shell-1' })
    ),
    step(
      'In your second terminal, you run <code>docker run</code> for the ' +
        '<code>nc-client</code> container, whose Docker CLI also connects to ' +
        'the Docker daemon.',
      spawned('node-docker-cli-2', {
        shell: 'node-shell-2',
        edge: 'edge-shell-2-docker-cli-2'
      }),
      connect(CLIENT_DOCKER, { after: launched(CLIENT_COMMAND) + 0.2 })
    ),
    step(
      'The Docker daemon runs Bash in the <code>nc-client</code> container, ' +
        'on the same <code>bridge</code> network.',
      data(CLIENT_DOCKER, 'run bash').whole(),
      child('node-client-bash', 'edge-dockerd-client-bash', { after: ARRIVED })
    ),
    step(
      `You type <code>${CONNECT_COMMAND}</code>: netcat connects to port 3000 ` +
        'at the address of <code>nc-server</code> on the <code>bridge</code> ' +
        'network.',
      spawned('node-client-nc', { shell: 'node-shell-2' }),
      connect(CONNECTION, {
        after: launched(CONNECT_COMMAND, { edge: false }) + 0.25
      })
    ),
    step(
      'You type <code>Hello</code> in <code>nc-client</code> and press Enter. ' +
        'Its netcat sends it over the connection…',
      hello.toMiddle()
    ),
    step(
      '…and the netcat of <code>nc-server</code> prints it in your first ' +
        'terminal.',
      hello.onward()
    ),
    step(
      'You type <code>World</code> in <code>nc-server</code> and press ' +
        'Enter…',
      world.toMiddle()
    ),
    step(
      '…and the netcat of <code>nc-client</code> prints it. The two ' +
        'containers communicate over the <code>bridge</code> network.',
      world.onward()
    )
  ]
});
