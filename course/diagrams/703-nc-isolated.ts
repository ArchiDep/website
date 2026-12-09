// Two containers on two networks you created, in "Docker Isolation": as in the
// diagram of the default network, the Docker CLI asks the Docker daemon to run
// Bash in each container, and netcat is started in each Bash, but the client's
// connection never reaches the server, since Docker blocks the traffic between
// its networks. The fully drawn diagram keeps the blocked attempt, which is
// what it is about.
import {
  ARRIVED,
  child,
  connect,
  data,
  diagram,
  launched,
  show,
  spawned,
  step,
  waiting
} from '../src/diagrams/build/processes';

const SERVER_COMMAND =
  'docker run --name nc-server --network net1 --rm -it isolation-demo bash';
const CLIENT_COMMAND =
  'docker run --name nc-client --network net2 --rm -it isolation-demo bash';
const CONNECT_COMMAND = 'nc 172.18.0.2 3000';
const SERVER_DOCKER = 'edge-docker-cli-1-dockerd';
const CLIENT_DOCKER = 'edge-docker-cli-2-dockerd';
const CONNECTION = 'edge-client-nc-server-nc';

export default diagram({
  captions: {
    rest:
      'In this diagram, the Docker daemon runs two containers, each on one of ' +
      'the networks you created, with its own subnet. Docker blocks the ' +
      'traffic between them: the connection the netcat of ' +
      '<code>nc-client</code> attempts never reaches that of ' +
      '<code>nc-server</code>.',
    start:
      'Docker Desktop runs the Docker daemon, with the ' +
      '<code>isolation-demo</code> image you built and the <code>net1</code> ' +
      'and <code>net2</code> networks you created. Two terminals are open on ' +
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
        'on the <code>net1</code> network. The Docker CLI stays attached: ' +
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
        'this time on the other network, <code>net2</code>.',
      data(CLIENT_DOCKER, 'run bash').whole(),
      child('node-client-bash', 'edge-dockerd-client-bash', { after: ARRIVED })
    ),
    step(
      `You type <code>${CONNECT_COMMAND}</code>: netcat tries to connect to ` +
        'port 3000 at the address of <code>nc-server</code> on the ' +
        '<code>net1</code> network.',
      spawned('node-client-nc', { shell: 'node-shell-2' }),
      connect(CONNECTION, {
        after: launched(CONNECT_COMMAND, { edge: false }) + 0.25
      })
    ),
    step(
      'Docker blocks the traffic between its networks: the connection never ' +
        'reaches <code>nc-server</code>, and netcat waits.',
      show('block-client-nc-server-nc'),
      waiting('node-client-nc').start()
    )
  ]
});
