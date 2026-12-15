// Guess It on your server without Docker, at the start of "Deploy a web
// application with Docker Compose": a reminder of the three processes systemd
// runs, two of which the exercise runs with Docker instead. It has no steps,
// since the exercises that deployed these processes have already explained
// them.
import { diagram } from '../src/diagrams/build/processes';

export default diagram({
  captions: {
    rest:
      'In this diagram, a browser connects to nginx on port 80 of your server. ' +
      'nginx forwards the request to Guess It on port 3000, which connects to ' +
      'PostgreSQL on port 5432. systemd, the init process, started all three ' +
      'when the server booted.',
    // Never shown without steps.
    start: ''
  },
  steps: []
});
