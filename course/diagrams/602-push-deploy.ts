// Deploying Guess It with a push in "Set up an automated deployment with Git
// hooks": Git on your computer reaches Git on the server through an SSH
// connection, and the server's Git runs the post-receive hook, which installs
// the dependencies and has systemd restart Guess It. Then, as in the TLS
// exercise, a browser reaches the new Guess It over HTTPS through nginx.
import {
  ARRIVED,
  child,
  connect,
  data,
  diagram,
  handOver,
  pulse,
  show,
  spawned,
  step,
  teardown,
  typedInto,
  waiting
} from '../src/diagrams/build/processes';

const SSH = 'edge-ssh-client-ssh-session';
const SYSTEMD = 'edge-systemctl-systemd';
const URL = 'https://guessit.jde.archidep2.ch';
const HTTPS = 'edge-browser-nginx';
const PROXY = 'edge-nginx-guessit';
const DATABASE = 'edge-guessit-postgresql';
const systemctlWaits = waiting('node-systemctl');
const browserWaits = waiting('node-browser');
const nginxWaits = waiting('node-nginx');
const guessitWaits = waiting('node-guessit');

export default diagram({
  captions: {
    rest:
      'In this diagram, a browser reaches Guess It over HTTPS, at ' +
      '<code>https://guessit.jde.archidep2.ch</code>, through nginx, which ' +
      'forwards the request to Guess It on port 3000. systemd, the init ' +
      'process, started all three, and restarts Guess It when a push deploys ' +
      'a new version: step through the diagram to see the push.',
    start:
      'You have committed a new title on your computer. On your server, ' +
      'systemd, the init process, started the SSH server, PostgreSQL, Guess ' +
      'It and nginx when the server booted. Guess It runs the previous ' +
      'version of its code.'
  },
  steps: [
    step(
      'You push your commit to your server with <code>git push archidep ' +
        'main</code>, in the terminal on your computer.',
      spawned('node-git-push', {
        shell: 'node-local-shell',
        edge: 'edge-local-shell-git-push'
      })
    ),
    step(
      'Git does not connect to your server itself: it starts <code>ssh</code>, ' +
        'the SSH client, with the username and IP address of the ' +
        '<code>archidep</code> remote.',
      child('node-ssh-client', 'edge-git-push-ssh-client')
    ),
    step(
      'The SSH client connects to port 22, where the SSH server is listening, ' +
        'and authenticates you with your SSH key, as when you log in.',
      connect(SSH)
    ),
    step(
      'The SSH server accepts the connection, and starts a new SSH session ' +
        'for it.',
      child('node-ssh-session', 'edge-sshd-ssh-session')
    ),
    step(
      'The SSH server hands the connection over to the new session, and goes ' +
        'back to waiting on port 22.',
      handOver(SSH)
    ),
    step(
      'The SSH client asked to run <code>git-receive-pack /srv/guessit</code> ' +
        'rather than a shell, so the session starts it: the part of Git that ' +
        'receives a push into the repository at that path.',
      child('node-receive-pack', 'edge-ssh-session-receive-pack')
    ),
    step(
      'Your new commit travels over the SSH connection, from Git on your ' +
        'computer to Git on your server.',
      data(SSH, 'commit').whole()
    ),
    step(
      '<code>git-receive-pack</code> works: it stores the commit, moves ' +
        '<code>main</code> to it, and updates the files of ' +
        '<code>/srv/guessit</code>, as <code>updateInstead</code> tells it to.',
      pulse('node-receive-pack')
    ),
    step(
      'Once <code>main</code> has moved, <code>git-receive-pack</code> runs ' +
        'the <code>post-receive</code> hook, as you, the user who pushed.',
      child('node-hook', 'edge-receive-pack-hook')
    ),
    step(
      'The hook runs <code>npm ci</code>, which installs Guess It’s ' +
        'dependencies in <code>/srv/guessit</code>.',
      child('node-npm', 'edge-hook-npm'),
      pulse('node-npm')
    ),
    step(
      '<code>npm ci</code> exits, and the hook runs <code>sudo systemctl ' +
        'restart guessit</code>.',
      teardown(['node-npm', 'edge-hook-npm']),
      child('node-systemctl', 'edge-hook-systemctl')
    ),
    step(
      '<code>systemctl</code> does not restart Guess It itself: it connects ' +
        'to systemd through a local socket, <code>/run/systemd/private</code>.',
      connect(SYSTEMD)
    ),
    step(
      '<code>systemctl</code> asks systemd to restart the Guess It service, ' +
        'and waits for the answer.',
      data(SYSTEMD, 'restart guessit').whole(),
      systemctlWaits.start()
    ),
    step(
      'systemd sends Guess It the <code>SIGTERM</code> signal, which asks it ' +
        'to stop.',
      data('edge-systemd-guessit-before-push', 'SIGTERM', {
        signal: true
      }).whole()
    ),
    step(
      'Guess It exits. It was still running the previous version of ' +
        '<code>server.js</code>, which Node.js read when Guess It started.',
      teardown(['node-guessit-before-push', 'edge-systemd-guessit-before-push'])
    ),
    step(
      'systemd starts Guess It again, as the <code>guessit</code> user. ' +
        'Node.js reads the new <code>server.js</code>, and Guess It listens ' +
        'on port 3000.',
      child('node-guessit', 'edge-systemd-guessit')
    ),
    step(
      'systemd answers <code>systemctl</code> that Guess It has restarted, ' +
        'and <code>systemctl</code> exits.',
      data(SYSTEMD, 'done', { reverse: true }).whole(),
      systemctlWaits.stop({ after: ARRIVED }),
      teardown(['node-systemctl', 'edge-hook-systemctl', SYSTEMD], {
        after: ARRIVED
      })
    ),
    step(
      'The hook prints <code>Deployment successful</code>, which travels back ' +
        'over the SSH connection. Git shows it in your terminal, on a line ' +
        'starting with <code>remote:</code>.',
      data(SSH, 'Deployment successful', { reverse: true }).whole()
    ),
    step(
      'The hook exits, then <code>git-receive-pack</code>. The SSH connection ' +
        'closes, the session and the SSH client exit, and so does ' +
        '<code>git push</code>: the push is done.',
      teardown([
        'node-hook',
        'edge-receive-pack-hook',
        'node-receive-pack',
        'edge-ssh-session-receive-pack',
        'node-ssh-session',
        'edge-sshd-ssh-session',
        SSH,
        'node-ssh-client',
        'edge-git-push-ssh-client',
        'node-git-push',
        'edge-local-shell-git-push'
      ])
    ),
    step(
      'Someone opens a browser on their computer.',
      teardown(['node-terminal', 'node-local-shell', 'node-sshd']),
      show('node-browser')
    ),
    step(
      'They type Guess It’s address into the browser, starting with ' +
        '<code>https://</code>. The browser looks up ' +
        '<code>guessit.jde.archidep2.ch</code> in the DNS, which answers with ' +
        'your server’s public IP address.',
      typedInto('node-browser', URL)
    ),
    step(
      'The browser connects to port 443, the default port of HTTPS, where ' +
        'nginx listens.',
      connect(HTTPS)
    ),
    step(
      'The browser sends an HTTP request for the home page over the ' +
        'connection, encrypted, and waits for the answer.',
      data(HTTPS, 'GET /').whole(),
      browserWaits.start()
    ),
    step(
      'nginx works: it decrypts the request, and picks the configuration that ' +
        'proxies it to <code>http://127.0.0.1:3000</code>.',
      pulse('node-nginx')
    ),
    step(
      'nginx connects to Guess It on port 3000, at <code>127.0.0.1</code>, ' +
        'the server’s own loopback address.',
      connect(PROXY)
    ),
    step(
      'nginx sends the request on to Guess It, in plain HTTP, and waits for ' +
        'the answer.',
      data(PROXY, 'GET /').whole(),
      nginxWaits.start()
    ),
    step(
      'Guess It works: Node.js runs the new version of its JavaScript code, ' +
        'which needs the leaderboard from the database.',
      pulse('node-guessit')
    ),
    step(
      'Guess It connects to PostgreSQL on port 5432, with the database URL ' +
        'systemd gave it from its configuration file.',
      connect(DATABASE)
    ),
    step(
      'Guess It sends its query over the connection.',
      data(DATABASE, 'SELECT …').whole(),
      guessitWaits.start()
    ),
    step(
      'PostgreSQL works, running the query, while Guess It waits for the ' +
        'answer.',
      pulse('node-postgresql')
    ),
    step(
      'The rows of the leaderboard travel back to Guess It.',
      data(DATABASE, 'rows', { reverse: true }).whole(),
      guessitWaits.stop({ after: ARRIVED })
    ),
    step(
      'Guess It works again, building the HTML page from the rows, with your ' +
        'new title.',
      pulse('node-guessit')
    ),
    step(
      'The page travels back to nginx, in plain HTTP, over the connection ' +
        'nginx opened.',
      data(PROXY, 'HTML', { reverse: true }).whole(),
      nginxWaits.stop({ after: ARRIVED })
    ),
    step(
      'nginx encrypts the page and sends it on to the browser, over the ' +
        'browser’s connection.',
      data(HTTPS, 'HTML', { reverse: true }).whole(),
      browserWaits.stop({ after: ARRIVED })
    ),
    step(
      'The browser works, decrypting and displaying the page with your new ' +
        'title.',
      pulse('node-browser')
    )
  ]
});
