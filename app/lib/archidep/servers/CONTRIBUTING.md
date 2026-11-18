# Contributing

This document describes the **Servers bounded context** of the ArchiDep
dashboard application. It is part of the application documented in the
[`app/CONTRIBUTING.md`][app-contributing] file at the application root, which
covers the overall architecture, the general [bounded context
anatomy][bounded-contexts], coding guidelines, [authorization][authorization]
and tooling that also apply here. Read that document first.

> **Note:** This is the largest context. Beyond its data model and public API,
> it has two runtime subsystems documented below: the
> [server-tracking](#server-tracking) processes and the [Ansible
> pipeline](#ansible-pipeline).

<!-- START doctoc generated TOC please keep comment here to allow auto update -->
<!-- DON'T EDIT THIS SECTION, INSTEAD RE-RUN doctoc TO UPDATE -->

- [Overview](#overview)
- [Context Structure](#context-structure)
- [Domain Model](#domain-model)
- [Servers](#servers)
  - [Servers of a class that has ended](#servers-of-a-class-that-has-ended)
- [Server Groups & Members](#server-groups--members)
- [Server Properties](#server-properties)
- [Use Cases](#use-cases)
- [Business Events](#business-events)
- [Authorization](#authorization)
- [Server Tracking](#server-tracking)
- [Ansible Pipeline](#ansible-pipeline)
- [Backups](#backups)
- [References](#references)

<!-- END doctoc generated TOC please keep comment here to allow auto update -->

---

## Overview

The Servers context (`ArchiDep.Servers`, [`servers.ex`](../servers.ex) /
[`context.ex`](./context.ex)) lets students **register the cloud server** they
create during the course and have the application **connect to it over SSH,
configure it with Ansible, and monitor it**.

Key concepts a contributor must understand:

- **A registered server.** A [`Server`](./schemas/server.ex) records the SSH
  connection details of a student's cloud machine. The application connects to
  it, runs setup steps, and tracks its live state. See [Servers](#servers).
- **Owners, groups and members are read-views.**
  [`ServerOwner`](./schemas/server_owner.ex),
  [`ServerGroup`](./schemas/server_group.ex) and
  [`ServerGroupMember`](./schemas/server_group_member.ex) are this context's
  views of the `user_accounts`, `classes` and `students` tables that the
  [Accounts](../accounts/CONTRIBUTING.md) and
  [Course](../course/CONTRIBUTING.md) contexts own. See [Server Groups &
  Members](#server-groups--members).
- **Expected vs. actual properties.** A server has both the
  [expected properties](#server-properties) defined for its class and the
  last-known properties gathered from the machine, so deviations can be flagged.
- **Quotas.** A student may own at most **5 servers** per class, of which at
  most **1** may be active at a time (see
  [`ServerOwner`](./schemas/server_owner.ex)).
- **Servers outlive their class.** A server registered during a class that has
  ended is never deleted, so a student who takes the course again keeps
  everything they registered the first time. What separates the two is [the
  current-group rule](#servers-of-a-class-that-has-ended).
- **Runtime subsystems.** Connecting, monitoring and configuring servers is
  performed by per-server [server-tracking](#server-tracking) processes and an
  [Ansible](#ansible-pipeline) execution pipeline. The use cases hand off to
  these; the context records the resulting [business events](#business-events).

---

## Context Structure

The context follows the standard [bounded context anatomy][bounded-contexts]:

- **Public API** — [`servers.ex`](../servers.ex) delegates to
  [`context.ex`](./context.ex) (which implements
  [`behaviour.ex`](./behaviour.ex)), which in turn routes each operation to a
  [use case](#use-cases). See [Use Cases](#use-cases) for the operations and the
  module that implements each.
- **Types** — [`types.ex`](./types.ex) (the server input data, plus the
  `server_job` and `server_problem` types describing live state).
- **Schemas** — [`schemas/`](./schemas), see [Domain Model](#domain-model).
- **Use cases** — [`use_cases/`](./use_cases), see [Use Cases](#use-cases).
- **Policy** — [`policy.ex`](./policy.ex), see [Authorization](#authorization).
- **Events** — [`events/`](./events), see [Business Events](#business-events).
- **PubSub** — [`pub_sub.ex`](./pub_sub.ex) broadcasts server
  create/update/delete on the `servers:new`, `server-groups:{id}:servers`,
  `server-owners:{id}:servers` and `servers:{id}` topics.
- **Runtime subsystems** (not part of the standard anatomy) — the
  [`server_tracking/`](./server_tracking) processes (with
  [`supervisor.ex`](./supervisor.ex) and the [`ssh.ex`](./ssh.ex) helpers) and
  the [`ansible/`](./ansible) pipeline (with the [`ansible.ex`](./ansible.ex)
  facade). See [Server Tracking](#server-tracking) and [Ansible
  Pipeline](#ansible-pipeline).
- **Backups** — [`backups.ex`](./backups.ex) and the
  [`backups/`](./backups) writer. See [Backups](#backups).

---

## Domain Model

The context's schemas and the database tables they back:

- [`Server`](./schemas/server.ex) (`servers`): A registered cloud server (see
  [Servers](#servers)).
- [`ServerOwner`](./schemas/server_owner.ex) (`user_accounts`): A read-view of
  the account that owns servers; also tracks the owner's server-count quotas.
- [`ServerGroup`](./schemas/server_group.ex) (`classes`): A read-view of a class
  as a group of servers (see [Server Groups &
  Members](#server-groups--members)).
- [`ServerGroupMember`](./schemas/server_group_member.ex) (`students`): A
  read-view of a student as a member of a server group.
- [`ServerProperties`](./schemas/server_properties.ex) (`server_properties`): A
  server's hardware/OS properties (see [Server Properties](#server-properties)).
- [`ServerRealTimeState`](./schemas/server_real_time_state.ex) (in-memory, not
  persisted): the live connection state and current job of a server, used by the
  [server-tracking](#server-tracking) processes to drive the UI.
- [`AnsiblePlaybook`](./schemas/ansible_playbook.ex) (in-memory),
  [`AnsiblePlaybookRun`](./schemas/ansible_playbook_run.ex)
  (`ansible_playbook_runs`) and
  [`AnsiblePlaybookEvent`](./schemas/ansible_playbook_event.ex)
  (`ansible_playbook_events`): the definition, executions and per-event log of
  the Ansible automation (see [Ansible Pipeline](#ansible-pipeline)).

`ServerOwner`, `ServerGroup` and `ServerGroupMember` are read-views of the
`user_accounts`, `classes` and `students` tables owned by the
[Accounts](../accounts/CONTRIBUTING.md#domain-model) and
[Course](../course/CONTRIBUTING.md#domain-model) contexts (the Servers context
only writes a few server-related fields, such as the owner's server-count
quotas).

---

## Servers

A [`Server`](./schemas/server.ex) is a student's registered cloud machine.
Notable fields:

- **SSH connection** — `ip_address` (unique within a class), `ssh_port` (default
  22), the initial `username` used for setup, the `app_username` the application
  uses afterwards (`archidep` for group members), and `ssh_host_keys`, the
  server's SSH host public keys, which the connection checks the key presented
  by the server against.
- **Ownership** — `owner` ([`ServerOwner`](./schemas/server_owner.ex)) and
  `group` ([`ServerGroup`](./schemas/server_group.ex)).
- **Properties** — `expected_properties` and `last_known_properties` (see
  [Server Properties](#server-properties)).
- **`secret_key`** — a per-server token used to authenticate the server's own
  ["notify up" callback](#use-cases).
- **`active`** flag and `version` (optimistic lock). A server cannot be active
  without `ssh_host_keys`, which the changesets validate and a database
  constraint enforces; an inactive server may have none.

**Lifecycle.** There is **no explicit status column**. A server's progress is
implicit in timestamp fields set as setup proceeds — `set_up_at` (initial
configuration done) and `open_ports_checked_at` (network verified) — together
with the `active` flag (`active?/3` also requires the owner and group to be
active). Its **live** connection state (connecting, connected, running a job,
problems, …) is held in the in-memory
[`ServerRealTimeState`](./schemas/server_real_time_state.ex) by the
[server-tracking](#server-tracking) processes, not in the database.

**Quotas.** Counts are tracked in
[`server_owner_counters`](./schemas/server_owner_counters.ex) (`server_count`,
`active_server_count`, with optimistic locks), keyed by **owner and class**,
read through [`ServerOwner`](./schemas/server_owner.ex), and enforced on
creation: at most **5 servers** and **1 active** at a time, per owner per class.

### Servers of a class that has ended

Servers are kept forever, and an owner keeps their account when they enrol
again, so the same account owns the servers of every class it has been through.
The one rule that separates them is on
[`Server`](./schemas/server.ex)`.active?/3`:

```elixir
owner.group_member == nil or owner.group_member.group_id == group.id
```

— a server is **current** only while its group is still the one its owner
belongs to. Everything that must ignore a past class's servers applies that
rule, and the [server-tracking](#server-tracking) orchestrator's query
(`list_active_servers/1`) is its query-level twin, so such a server simply stops
being tracked when its owner moves on.

Three consequences worth knowing, because each is a thing that would otherwise
follow an owner from one year to the next:

- **The quotas are per class** (above), so a class that has ended cannot leave
  someone unable to register anything in the class they are in now.
- **Uniqueness is per class.** `servers_unique_ip_address` is `(class_id,
ip_address)` and `servers_unique_name` is `(class_id, user_account_id, name)`,
  so the same machine may be registered again, under the same name, in a later
  class. Address uniqueness only has to stop two _tracked_ records from fighting
  over one machine, and tracking is already confined to the current class by the
  rule above.
- **They stay visible to their owner**, listed by `list_my_servers/1` like any
  other, since the point of keeping them is that the student can still see what
  they built. Nothing can be done to them — the [policy](#authorization) matches
  the member's group against the server's — so
  [`ServerView`](./server_view.ex)`.in_former_group?/1` marks them as past
  wherever an owner's own servers are shown.

---

## Server Groups & Members

A [`ServerGroup`](./schemas/server_group.ex) is the Servers-context view of a
[class](../course/CONTRIBUTING.md#classes): its `active`/date-window state,
`servers_enabled` flag, the teacher SSH public keys to install on the servers
(`ssh_public_keys_to_install`), and the class's expected server properties. A
[`ServerGroupMember`](./schemas/server_group_member.ex) is the view of a
[student](../course/CONTRIBUTING.md#students): their `username`,
`username_confirmed`, `domain`, and `active`/`servers_enabled` flags, linked to
a `ServerOwner` once they log in.

These read-views are how the Servers context enforces that a student may only
add servers when their class and membership allow it (see
[Authorization](#authorization)).

---

## Server Properties

[`ServerProperties`](./schemas/server_properties.ex) (`server_properties` table)
describes a server's hardware and OS: `hostname`, `machine_id`, CPU/core/vCPU
counts, `memory`, `swap`, `architecture`, `os_family`, `distribution` (and
release/version). It is **shared with the Course context**, which owns the
_expected_ properties of a class (see [Expected Server
Properties](../course/CONTRIBUTING.md#expected-server-properties)).

Each [`Server`](./schemas/server.ex) references two `ServerProperties` records:

- `expected_properties` — what the class expects (a template, where
  blank/`0`/`*` values mean "any").
- `last_known_properties` — the actual values gathered from the machine via
  Ansible facts.

`detect_mismatches/2` compares the two (with tolerances — e.g. 20% for memory,
10% for swap) so the UI can warn about servers that do not match expectations
(e.g. an oversized, costly VM, or the wrong OS).

---

## Use Cases

Each public operation of [`servers.ex`](../servers.ex) is implemented by a use
case module under [`use_cases/`](./use_cases). Write operations have
`validate_*` companions that return a changeset for live form validation. Most
server operations are **student self-service on their own server**; the
exceptions are marked **root-only**.

**Server management**

- [`CreateServer`](./use_cases/create_server.ex) — `create_server/3` (+
  `validate_server/3`): register a server in a group (allowed for a confirmed,
  servers-enabled group member).
- [`UpdateServer`](./use_cases/update_server.ex) — `update_server/3` (+
  `validate_existing_server/3`): edit a server. Routed through the
  [server-tracking](./server_tracking) manager so it is not changed while busy.
- [`DeleteServer`](./use_cases/delete_server.ex) — `delete_server/2`: remove a
  server. **Root-only.**
- [`ManageServer`](./use_cases/manage_server.ex) — `retry_connecting/2` and
  `retry_checking_open_ports/2` (owner), and `retry_ansible_playbook/3` and
  `retry_checking_sudo_access/2` (**root-only**): retry a failed step. Hands off
  to the [server-tracking](./server_tracking) manager.
- [`ResetServerSetup`](./use_cases/reset_server_setup.ex) —
  `reset_server_setup/2`: set a server up again, as a new one. **Root-only.**
- [`ServerCallbacks`](./use_cases/server_callbacks.ex) — `notify_server_up/2`:
  a callback the **server itself** makes when it comes online, authenticated by
  the server's `secret_key` ([`Phoenix.Token`](./use_cases/server_callbacks.ex),
  no user session).

**Reads**

- [`ReadServers`](./use_cases/read_servers.ex) — `list_my_servers/1`,
  `fetch_server/2` (own servers), `fetch_active_server_for_group_member/2`, and
  the live-read-model pairs `subscribe_server/1` + `refresh_server/2` (one
  server), `subscribe_my_servers/1` + `refresh_my_servers/3` (the owner's list),
  and `subscribe_active_server_for_member/1` +
  `refresh_active_server_for_member/4` (a group member's single active server,
  for the admin student detail page).
- [`ReadServerGroups`](./use_cases/read_server_groups.ex) —
  `list_server_groups/1`, `fetch_server_group/2`, `list_server_group_members/2`,
  `list_all_servers_in_group/2`, `list_active_servers_in_group/2` (the active
  server of each member, for the class exports), `subscribe_server_group_servers/2` +
  `refresh_server_ids/2` (**root-only**, the live-read-model pair for a group's
  set of server IDs), and `fetch_authenticated_server_group_member/1` (any
  authenticated user, to load their own membership).
- [`ReadAnsible`](./use_cases/read_ansible.ex) —
  `fetch_ansible_playbook_runs/1`, `fetch_ansible_playbook_run/2`,
  `fetch_ansible_playbook_events_for_run/2` (**root-only**).

---

## Business Events

Following the application's [event-logging convention][bounded-contexts], every
significant action is persisted as a business event under [`events/`](./events),
on the `servers:servers:{id}` stream. Many are recorded by the runtime
subsystems as setup progresses.

- **Lifecycle:** [`ServerCreated`](./events/server_created.ex),
  [`ServerUpdated`](./events/server_updated.ex),
  [`ServerDeleted`](./events/server_deleted.ex).
- **Connection:** [`ServerConnected`](./events/server_connected.ex),
  [`ServerDisconnected`](./events/server_disconnected.ex),
  [`ServerReconnecting`](./events/server_reconnecting.ex),
  [`ServerRetriedConnecting`](./events/server_retried_connecting.ex),
  [`ServerNotifiedUp`](./events/server_notified_up.ex).
- **Setup & checks:** [`ServerSetUp`](./events/server_set_up.ex),
  [`ServerSetupReset`](./events/server_setup_reset.ex),
  [`ServerFactsGathered`](./events/server_facts_gathered.ex),
  [`ServerOpenPortsChecked`](./events/server_open_ports_checked.ex),
  [`ServerRetriedCheckingOpenPorts`](./events/server_retried_checking_open_ports.ex),
  [`ServerRetriedCheckingSudoAccess`](./events/server_retried_checking_sudo_access.ex).
- **Ansible:**
  [`AnsiblePlaybookRunStarted`](./events/ansible_playbook_run_started.ex),
  [`AnsiblePlaybookRunRunning`](./events/ansible_playbook_run_running.ex),
  [`AnsiblePlaybookRunFinished`](./events/ansible_playbook_run_finished.ex),
  [`AnsiblePlaybookEventOccurred`](./events/ansible_playbook_event_occurred.ex),
  [`ServerRetriedAnsiblePlaybook`](./events/server_retried_ansible_playbook.ex).

---

## Authorization

The context's [`Policy`](./policy.ex) implements the application-wide
[`ArchiDep.Policy` behaviour][authorization]. Root users may do anything;
otherwise:

- A **group member** may `create_server`/`validate_server` in their group only
  if their username is confirmed and servers are enabled (at the group or member
  level).
- A **server owner** may `fetch_server`, `update_server` (and its validation),
  `retry_connecting` and `retry_checking_open_ports` on their **own** servers
  (still subject to the confirmed/enabled checks for updates).
- Any authenticated user may `list_my_servers` and
  `fetch_authenticated_server_group_member`.
- **Root-only:** `delete_server`, `reset_server_setup`,
  `retry_ansible_playbook`, `retry_checking_sudo_access`, all the server-group
  and Ansible read operations, `list_all_servers_in_group` and
  `list_active_servers_in_group`.
- `notify_server_up` is not user-authorized at all — it is authenticated by the
  server's `secret_key`.

Failed authorization on group/server lookups is deliberately reported as
"not found" to avoid leaking the existence of other groups/servers.

---

## Server Tracking

Once a server is registered, the application keeps a tree of supervised
processes **per server** that connect to it over SSH, drive its setup, and track
its live state. This is the **server-tracking** subsystem
([`server_tracking/`](./server_tracking)).

The supervision tree is rooted at
[`ArchiDep.Servers.Supervisor`](./supervisor.ex) (a child of the application
supervisor):

```text
ArchiDep.Servers.Supervisor                      (rest_for_one)
├── Ansible.Pipeline.AnsiblePipelineSupervisor    — the Ansible pipeline (see Ansible Pipeline)
├── ServerTracking.ServerDynamicSupervisor        — starts one supervisor per tracked server
│   └── ServerTracking.ServerSupervisor           — per server (rest_for_one)
│       ├── ServerTracking.ServerManager          — lifecycle state machine
│       └── ServerTracking.ServerConnection        — SSH connection
└── ServerTracking.ServersOrchestrator            — decides which servers to track
```

- **[`ServersOrchestrator`](./server_tracking/servers_orchestrator.ex)** decides
  which servers should be tracked and starts/stops their per-server supervisors
  through the
  [`ServerDynamicSupervisor`](./server_tracking/server_dynamic_supervisor.ex).
- Each tracked server gets a
  [`ServerSupervisor`](./server_tracking/server_supervisor.ex) running two
  GenServers:
  - **[`ServerManager`](./server_tracking/server_manager.ex)** is the per-server
    state machine. Following the [API/implementation split][bounded-contexts]
    convention, its logic lives in
    [`ServerManagerState`](./server_tracking/server_manager_state.ex), which
    determines the next action from the current state (the `server_job` and
    `server_problem` types in [`types.ex`](./types.ex)): connect, gather facts,
    check open ports, run [Ansible](./ansible) setup playbooks, surface problems
    and handle retries. It records the [business events](#business-events) and
    holds the [`ServerRealTimeState`](./schemas/server_real_time_state.ex). A
    [`ServerManagerBehaviour`](./server_tracking/server_manager_behaviour.ex)
    lets it be mocked in tests.
  - **[`ServerConnection`](./server_tracking/server_connection.ex)** owns the
    actual SSH connection (Erlang's `:ssh` to connect, [SSHEx][ssh-ex] to run
    commands). It is linked to the SSH process, so it crashes if the connection
    drops; the supervisor restarts it and the `ServerManager` triggers a
    reconnection. Its state machine is
    [`ServerConnectionState`](./server_tracking/server_connection_state.ex)
    (diagrammed below).
- **[`ServerProblems`](./server_tracking/server_problems.ex)** provides helpers
  to create and identify the problems a server can have (failed connection,
  authentication, port checks, etc.).
- **[`ArchiDep.Servers.SSH`](./ssh.ex)** holds SSH helpers used throughout:
  parsing and validating SSH host public keys (see
  [`SSHHostKey`](./ssh/ssh_host_key.ex), which also computes their MD5/SHA-256
  fingerprints) and locating the application's SSH key pair from configuration.
  [`KeyCallback`](./ssh/key_callback.ex) is the `:ssh` key callback through
  which `ServerConnection` verifies a server's host key against its registered
  keys, so that an unknown key can be reported with its algorithm.

The [`ServerConnection`](./server_tracking/server_connection.ex) state machine
([`ServerConnectionState`](./server_tracking/server_connection_state.ex))
governs (re)connection:

```mermaid
stateDiagram-v2
    [*] --> not_connected
    not_connected --> connection_pending: connection process ready
    connection_pending --> connecting: connect
    connecting --> connected: success
    connecting --> connection_failed: failure
    connecting --> retry_connecting: failure while retrying
    connection_failed --> connecting: retry
    retry_connecting --> connecting: retry
    connected --> reconnecting: connection issue
    reconnecting --> connected: success
    reconnecting --> connection_failed: failure
    connected --> disconnected: SSH connection crashes
    disconnected --> retry_connecting: reconnect
```

The [use cases](#use-cases) hand off to this subsystem: creating, updating and
deleting a server, and the retry operations, route through the `ServerManager`
(which refuses changes while the server is busy), and `notify_server_up` wakes a
manager that is waiting for its server to come online.

**Real-time state for the UI.** The
[`ServerTracker`](./server_tracking/server_tracker.ex) GenServer exposes the
live state of a set of servers to the web layer over [Phoenix
Tracker][phoenix-tracker] (the `ArchiDep.Tracker` on the `servers` topic). A
live view starts a `ServerTracker` for the servers it displays and receives
updates as their state changes.

This is how a cloud server's live state — connection status, setup progress and
problems — reaches a student's screen during the exercises, with no polling:

```mermaid
flowchart LR
    browser(["Student's browser"])

    subgraph web["Web layer (per connected browser)"]
        lv["LiveView<br/>(MyServersLive / ServerLive / …)"]
        st["ServerTracker<br/>(GenServer started by the live view)"]
    end

    tracker["Phoenix.Tracker — ArchiDep.Tracker<br/>(servers topic)"]

    subgraph tracking["Per-server tracking"]
        sm["ServerManager<br/>(holds ServerRealTimeState)"]
    end

    browser -. "mount /live<br/>(session validated by LiveAuth)" .-> lv
    lv -. "on mount: track displayed servers" .-> st
    sm -- "track / update<br/>%{state: ServerRealTimeState}" --> tracker
    tracker -- "presence diff" --> st
    st -- "{:server_state, id, state}" --> lv
    lv -- "render diff over /live socket" --> browser
```

Reading the diagram:

- **Dashed edges** are the one-time setup: the browser mounts the LiveView over
  the authenticated `/live` socket (the session is validated by
  [`LiveAuth`](../../archidep_web/live_auth.ex) `on_mount`), and on mount the
  LiveView starts a `ServerTracker` for the servers it displays.
- **Solid edges** are the runtime data flow: each per-server
  [`ServerManager`](./server_tracking/server_manager.ex) publishes its
  [`ServerRealTimeState`](./schemas/server_real_time_state.ex) to the shared
  `Phoenix.Tracker` as that state changes (driven upstream by the SSH connection
  and Ansible progress); the LiveView's `ServerTracker` receives the presence
  diff and forwards a `{:server_state, id, state}` message, and the LiveView
  re-renders and pushes the DOM diff to the browser.

---

## Ansible Pipeline

The application configures and inspects each server by running
[Ansible][ansible] against it. Because many servers may need work at once, runs
go through a **GenStage pipeline** ([`ansible/`](./ansible)) that bounds
concurrency and applies back-pressure, supervised by
[`AnsiblePipelineSupervisor`](./ansible/pipeline/ansible_pipeline_supervisor.ex)
(a child of the [Servers supervisor](#server-tracking)).

- **[`AnsiblePipelineQueue`](./ansible/pipeline/ansible_pipeline_queue.ex)** is
  a GenStage **producer**. The [`ServerManager`](#server-tracking) enqueues
  tasks on it — gathering a server's facts, or running a playbook with a set of
  variables — and it dispatches them according to consumer demand. If a server
  goes offline, its pending tasks are dropped.
- **[`AnsiblePipelineConsumer`](./ansible/pipeline/ansible_pipeline_consumer.ex)**
  is a `ConsumerSupervisor` that starts one
  [`AnsiblePipelineRunner`](./ansible/pipeline/ansible_pipeline_runner.ex) task
  per dispatched task (playbooks run only while the server is online).
- **[`Runner`](./ansible/runner.ex)** invokes the Ansible command-line tool in a
  subprocess via [ExCmd][ex-cmd] (which streams its output with back-pressure).
  It makes Ansible emit machine-readable output — JSON for fact gathering and
  **JSONL** (one event per line) for playbook runs — so events can be processed
  as they happen.
- **[`Tracker`](./ansible/tracker.ex)** consumes that stream: it persists the
  [`AnsiblePlaybookRun`](./schemas/ansible_playbook_run.ex) and each
  [`AnsiblePlaybookEvent`](./schemas/ansible_playbook_event.ex), emits the
  corresponding [Ansible business events](#business-events), and reports live
  events and success/failure back to the `ServerManager`.

The playbooks themselves are bundled in
[`priv/ansible/playbooks`](../../../priv/ansible) (e.g. `setup.yml`) and baked
into the application at compile time by
[`PlaybooksRegistry`](./ansible/playbooks_registry.ex); the
[`ArchiDep.Servers.Ansible`](./ansible.ex) facade exposes them (e.g.
`setup_playbook/0`). [`Pipeline`](./ansible/pipeline.ex) identifies the default
pipeline so that tests can run an isolated one. Teachers can review past runs
and their events through the [`fetch_ansible_playbook_*` read
operations](#use-cases).

Putting the runtime subsystems together, setting up a freshly registered server
looks like this:

```mermaid
sequenceDiagram
    actor Student
    participant Ctx as Servers context
    participant Mgr as ServerManager
    participant Conn as ServerConnection
    participant Pipe as Ansible pipeline
    participant Srv as Cloud server
    Student->>Ctx: register server
    Ctx->>Mgr: start tracking
    Srv-->>Ctx: notify up (token)
    Ctx->>Mgr: wake
    Mgr->>Conn: connect over SSH
    Conn->>Srv: :ssh connect
    Mgr->>Pipe: gather facts
    Pipe->>Srv: ansible (facts)
    Pipe-->>Mgr: facts
    Mgr->>Pipe: run setup playbook
    Pipe->>Srv: ansible-playbook setup.yml
    Pipe-->>Mgr: events + result
    Mgr-->>Ctx: record events, update live state
```

The `notify up (token)` arrow above is a single step in that overview, but the
token behind it has a lifecycle of its own. Each server has a per-server
`secret_key` (see [Domain Model](#domain-model)); the application never sends the
`secret_key` itself to the server — it provisions a **signed token** derived from
it, and the server replays that token to authenticate its callback:

```mermaid
sequenceDiagram
    participant Mgr as ServerManager
    participant Pipe as Ansible (setup.yml)
    participant Srv as Cloud server
    participant API as ServerCallbacksController
    participant UC as Servers.notify_server_up/2

    Note over Mgr,Srv: During setup — app-initiated over SSH
    Mgr->>Mgr: Token.sign(secret_key, "server auth", server_id)
    Mgr->>Pipe: run setup.yml with server_token var
    Pipe->>Srv: write /etc/archidep/token (+ server-id),<br/>install notify-server-up script

    Note over Srv,Mgr: Later — each time the server boots
    Srv->>API: POST /api/callbacks/servers/{id}/up<br/>Authorization: Bearer &lt;token&gt;
    API->>UC: notify_server_up(server_id, token)
    UC->>UC: Token.verify(secret_key, "server auth", token)
    alt valid token
        UC->>Mgr: wake (record ServerNotifiedUp)
        UC-->>API: :ok
        API-->>Srv: 202 Accepted
    else missing / invalid token, or server not found
        UC-->>API: :server_not_found
        API-->>Srv: 401 Unauthorized
    end
```

The token is a [`Phoenix.Token`](./use_cases/server_callbacks.ex) scoped to
`"server auth"` and valid for one year. Verification uses the **same**
per-server `secret_key`, so the application never stores the token itself.
Failures — a missing bearer header, an invalid or expired token, or an unknown
server — are all reported as `401`, and an unknown server is still verified
against a dummy key to keep the response time constant (mitigating timing
attacks).

---

## Backups

The students' servers are backed up for the teacher to restore a student's data
if their server fails. The application's part is small, and optional: given the
backups' configuration (`ArchiDep.Config.servers/2`), the [setup
playbook](#ansible-pipeline) installs a local backup on each server, and a
[`ServerListWriter`](./backups/server_list_writer.ex) writes the list of servers
to back up, which the course server reads to pull the backups into a central
repository. [`Backups`](./backups.ex) builds both the playbook's variables and
the list; the course server's side is not in this repository.

---

## References

- [Application documentation][app-contributing] — overall architecture,
  [bounded context anatomy][bounded-contexts] and [authorization][authorization]
- [Course context](../course/CONTRIBUTING.md) — owns the classes/students and
  the [expected server
  properties](../course/CONTRIBUTING.md#expected-server-properties)
- [SSH][ssh] and [Ansible][ansible] — used by the runtime subsystems to set up
  and monitor servers

[app-contributing]: ../../../CONTRIBUTING.md
[authorization]: ../../../CONTRIBUTING.md#authorization
[bounded-contexts]: ../../../CONTRIBUTING.md#bounded-contexts
[ssh]: https://en.wikipedia.org/wiki/Secure_Shell
[ssh-ex]: https://github.com/witchtails/sshex
[ansible]: https://docs.ansible.com
[ex-cmd]: https://hexdocs.pm/ex_cmd/readme.html
[phoenix-tracker]: https://hexdocs.pm/phoenix_pubsub/Phoenix.Tracker.html
