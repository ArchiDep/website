defmodule ArchiDep.Servers.Ansible.SetupPlaybookSmokeTest do
  # Runs the real `priv/ansible/playbooks/setup.yml` — the playbook students'
  # servers are provisioned with — against a throwaway Ubuntu host that boots
  # systemd, and certifies the machinery it installs actually works on a real
  # host: the playbook does its work and converges, the boot-time notify unit
  # sends the server-up callback the app expects, the installed port listener
  # opens ports that answer the HTTP probe the server manager runs and then
  # exits on its own, and the backups take snapshots that the course server can
  # copy over SFTP with the restricted backup key alone. This is the drift
  # canary for the playbook itself — an Ubuntu, ansible-core, collection, Python
  # or restic change that breaks provisioning fails here, where every mocked
  # pipeline test would miss it. Unlike `RunnerCompatibilityTest`, which pins
  # the callback output format with a trivial playbook, this drives the
  # production playbook end to end. See the "Testing external-tool
  # compatibility" section in `docs/testing.md`.
  use ExUnit.Case, async: true

  import Hammox
  alias ArchiDep.Servers.Ansible.Runner
  alias ArchiDep.Support.UbuntuServerContainer

  @moduletag :external
  # Provisioning downloads restic, and the backup tests install PostgreSQL.
  @moduletag timeout: :timer.minutes(10)

  @playbook Path.join(File.cwd!(), "priv/ansible/playbooks/setup.yml")

  @api_base_url "https://archidep.example.test"
  @server_id "b7e8c2d1-4a3a-4c9b-9f2e-1e6b7a5d2c3f"
  @server_token "smoke-test-token"
  # A well-known valid key (the `test/priv/ssh` fixture public key). The
  # playbook forces the authorized-key comment to `ArchiDep`, so the installed
  # key carries that comment rather than the input's `archidep` — a rewrite the
  # state projection below certifies.
  @authorized_key_input "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE1Q2L2jlt2R71iHClMbx1uIIkKbBGMwGo5c1gFJVArH archidep"

  # The image the course server's backup container is built on. It creates the
  # central repository, and the template repository the server's local
  # repository is initialized from, as the course server does.
  @restic_image "restic/restic:0.19.1"
  @central_restic_password "smoke-test-central-password"
  @restic_password "smoke-test-local-password"
  @backup_tags ["username:jdoe", "email:jane.doe@example.ch"]
  # Where the tests put the private half of the backup key on the host, to
  # connect over SFTP as the course server does.
  @backup_private_key_path "/root/archidep-backup-key"
  @backup_ssh_command "ssh -i #{@backup_private_key_path} -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes archidep@127.0.0.1"

  # The ports `ArchiDep.Servers.ServerTracking.ServerManagerState` probes via
  # `sudo test-ports`; the port-listener test opens exactly these.
  @port_listener_ports [80, 443, 3000, 3001]

  # Mirrors `ServerManager.check_port_open/2`: GET each port over HTTP and
  # report the status code (or `unreachable`), so the listener test certifies
  # the same contract the app relies on — a port answers HTTP, not just accepts
  # a socket — using the Python 3 the managed node already ships.
  @http_probe_script """
  import sys, urllib.request
  for port in sys.argv[1:]:
      try:
          with urllib.request.urlopen("http://127.0.0.1:" + port, timeout=5) as response:
              status = str(response.status)
      except Exception:
          status = "unreachable"
      print("%s=%s" % (port, status))
  """

  # A fake `curl` that records its argument vector, so the notify test can
  # assert exactly what the unit's script asks curl to send without needing a
  # reachable endpoint (the image ships no real curl anyway). curl's own output
  # is never consumed, so there is no tool-output contract to exercise — only
  # the request the script constructs, which the recorded argv captures.
  @curl_shim """
  #!/usr/bin/env bash
  for arg in "$@"; do printf '%s\\n' "$arg"; done > /tmp/curl-invocation
  """

  # One `bash` invocation projecting the whole post-setup state of the host into
  # `key=value` lines, so the test asserts every artifact the playbook is
  # responsible for at once. Each field suppresses stderr and tolerates a
  # missing target, so an artifact the playbook failed to create surfaces as an
  # empty value that fails the whole-map equality below rather than as noise.
  @state_script """
  restic() { /usr/local/bin/restic --no-cache --repo /var/lib/archidep/backup --password-file /etc/archidep/restic-password "$@"; }
  echo "app_user_groups=$(id -nG archidep 2>/dev/null)"
  echo "app_user_shell=$(getent passwd archidep 2>/dev/null | cut -d: -f7)"
  echo "app_user_home=$(getent passwd archidep 2>/dev/null | cut -d: -f6)"
  echo "authorized_keys_perms=$(stat -c '%a %U:%G' /home/archidep/.ssh/authorized_keys 2>/dev/null)"
  echo "authorized_keys_content=$(paste -sd '|' /home/archidep/.ssh/authorized_keys 2>/dev/null)"
  echo "config_dir_perms=$(stat -c '%a %U:%G' /etc/archidep 2>/dev/null)"
  echo "server_id_perms=$(stat -c '%a %U:%G' /etc/archidep/server-id 2>/dev/null)"
  echo "server_id_content=$(cat /etc/archidep/server-id 2>/dev/null)"
  echo "token_perms=$(stat -c '%a %U:%G' /etc/archidep/token 2>/dev/null)"
  echo "token_content=$(cat /etc/archidep/token 2>/dev/null)"
  echo "notify_script_perms=$(stat -c '%a %U:%G' /usr/local/sbin/archidep-notify-server-up 2>/dev/null)"
  echo "notify_callback_url=$(grep -oE 'https?://[^\"]+' /usr/local/sbin/archidep-notify-server-up 2>/dev/null | head -1)"
  echo "notify_unit_perms=$(stat -c '%a %U:%G' /etc/systemd/system/archidep-notify-server-up.service 2>/dev/null)"
  echo "notify_enabled=$(systemctl is-enabled archidep-notify-server-up.service 2>/dev/null || true)"
  echo "notify_active=$(systemctl is-active archidep-notify-server-up.service 2>/dev/null || true)"
  echo "port_listener_perms=$(stat -c '%a %U:%G' /usr/local/bin/port-listener 2>/dev/null)"
  echo "test_ports_perms=$(stat -c '%a %U:%G' /usr/local/sbin/test-ports 2>/dev/null)"
  echo "sudoers_perms=$(stat -c '%a' /etc/sudoers.d/archidep 2>/dev/null)"
  echo "app_user_passwordless_sudo=$(runuser -u archidep -- sudo -n whoami 2>/dev/null || echo denied)"
  echo "restic_version=$(/usr/local/bin/restic version 2>/dev/null | cut -d ' ' -f 1-2)"
  echo "restic_perms=$(stat -c '%a %U:%G' /usr/local/bin/restic 2>/dev/null)"
  echo "restic_password_perms=$(stat -c '%a %U:%G' /etc/archidep/restic-password 2>/dev/null)"
  echo "restic_password_content=$(cat /etc/archidep/restic-password 2>/dev/null)"
  echo "backup_tags_perms=$(stat -c '%a %U:%G' /etc/archidep/backup-tags 2>/dev/null)"
  echo "backup_tags_content=$(python3 -c 'import sys; print(repr(open(sys.argv[1]).read()))' /etc/archidep/backup-tags 2>/dev/null)"
  echo "backup_script_perms=$(stat -c '%a %U:%G' /usr/local/sbin/archidep-backup 2>/dev/null)"
  echo "backup_service_perms=$(stat -c '%a %U:%G' /etc/systemd/system/archidep-backup.service 2>/dev/null)"
  echo "backup_timer_perms=$(stat -c '%a %U:%G' /etc/systemd/system/archidep-backup.timer 2>/dev/null)"
  echo "backup_timer_enabled=$(systemctl is-enabled archidep-backup.timer 2>/dev/null || true)"
  echo "backup_timer_active=$(systemctl is-active archidep-backup.timer 2>/dev/null || true)"
  echo "data_dir_perms=$(stat -c '%a %U:%G' /var/lib/archidep 2>/dev/null)"
  echo "dumps_dir_perms=$(stat -c '%a %U:%G' /var/lib/archidep/dumps 2>/dev/null)"
  echo "repository_perms=$(stat -c '%a %U:%G' /var/lib/archidep/backup 2>/dev/null)"
  echo "repository_config_perms=$(stat -c '%a %U:%G' /var/lib/archidep/backup/config 2>/dev/null)"
  echo "repository_acl=$(getfacl --omit-header --absolute-names /var/lib/archidep/backup 2>/dev/null | grep -v '^$' | paste -sd ' ')"
  echo "repository_locks_acl=$(getfacl --omit-header --absolute-names /var/lib/archidep/backup/locks 2>/dev/null | grep -v '^$' | paste -sd ' ')"
  echo "repository_chunker_polynomial=$(restic cat config 2>/dev/null | python3 -c 'import json, sys; print(json.load(sys.stdin)["chunker_polynomial"])' 2>/dev/null)"
  echo "backup_enabled_perms=$(stat -c '%a %U:%G' /var/lib/archidep/backup-enabled 2>/dev/null)"
  """

  # Lists the snapshots of a repository as JSON, projected onto what the course
  # server relies on: whose server a snapshot is of (its host and tags), what it
  # holds, and the summary fields the size cap and the metrics read. The value
  # of the `backup-id` tag is a fresh UUID, which the projection replaces with
  # `<uuid>` when it is one, so that the tags can be asserted whole; the tag
  # itself is also returned, to tell the snapshots apart and to match a snapshot
  # copied into another repository with the original.
  @snapshots_script """
  import json, re, subprocess, sys
  snapshots = json.loads(subprocess.run(sys.argv[1:] + ["snapshots", "--json"], check=True, capture_output=True).stdout)
  uuid = re.compile(r"^backup-id:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
  print(json.dumps([
      {
          "backup_id": next((tag for tag in snapshot["tags"] if tag.startswith("backup-id:")), None),
          "hostname": snapshot["hostname"],
          "paths": snapshot["paths"],
          "tags": sorted("backup-id:<uuid>" if uuid.match(tag) else tag for tag in snapshot["tags"]),
          "username": snapshot["username"],
          "summary": sorted(
              key for key in ["backup_start", "backup_end", "data_added_packed", "total_bytes_processed"]
              if key in snapshot.get("summary", {})
          ),
      }
      for snapshot in snapshots
  ]))
  """

  setup :verify_on_exit!

  setup_all do
    backups = create_backup_fixtures!()
    target = UbuntuServerContainer.start!()
    # Provision once here so the per-test assertions below are independent of
    # ExUnit's randomized order (they only need the host already set up). The
    # `Cmd` façade mock must be stubbed in this process too, since `run_setup/2`
    # runs the real ansible-playbook here (see the per-test `setup` for the
    # `stub/3`-not-`stub_with/2` rationale).
    stub(ArchiDep.Cmd.Mock, :stream, &ExCmd.stream/2)
    setup_run = run_setup(target, backups)

    # Fail the whole module with one actionable error (the SSH reason when the
    # host was unreachable) rather than letting every slice test cascade off an
    # unprovisioned host.
    if List.last(setup_run) != {:exit, {:status, 0}} do
      raise provisioning_error(setup_run)
    end

    # PostgreSQL is installed after provisioning, as a student would install it,
    # so that the backups dump its databases. The image's `policy-rc.d` stops
    # the package from starting it, and the systemd triggers of the
    # installation briefly leave systemd unreachable, so it is started
    # afterwards, retrying until systemd answers.
    UbuntuServerContainer.exec!(target, [
      "bash",
      "-c",
      """
      set -e
      apt-get update -q
      DEBIAN_FRONTEND=noninteractive apt-get install -q -y --no-install-recommends postgresql
      for attempt in $(seq 30); do
        systemctl start postgresql 2>/dev/null && systemctl is-active --quiet postgresql && exit 0
        sleep 1
      done
      exit 1
      """
    ])

    install_file(target, @backup_private_key_path, backups.private_key, "600")

    %{target: target, setup_run: setup_run, backups: backups}
  end

  setup do
    # Point the compile-time `Cmd` façade mock at real ExCmd so `Runner`'s
    # `Cmd.stream/2` runs the real ansible-playbook subprocess. `stub/3` maps
    # the one callback to `ExCmd.stream/2` directly, since `ExCmd` does not
    # declare the `Cmd` behaviour and so cannot be passed to `stub_with/2`.
    # Driving `Runner` from the test process keeps the stub in scope (no spawned
    # task).
    stub(ArchiDep.Cmd.Mock, :stream, &ExCmd.stream/2)
    :ok
  end

  test "the real setup.yml provisions a production-like host", %{
    target: target,
    setup_run: setup_run,
    backups: backups
  } do
    # A fresh host, so every task but fact-gathering and the checks reports
    # changed (that the run succeeded at all is enforced by `setup_all`).
    assert stats(setup_run) == %{
             "changed" => 32,
             "failures" => 0,
             "ignored" => 0,
             "ok" => 36,
             "rescued" => 0,
             "skipped" => 0,
             "unreachable" => 0
           }

    # The whole state the playbook is responsible for, asserted at once.
    assert host_state(target) == %{
             "app_user_groups" => "archidep sudo",
             "app_user_shell" => "/bin/bash",
             "app_user_home" => "/home/archidep",
             "authorized_keys_perms" => "600 archidep:archidep",
             "authorized_keys_content" =>
               "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE1Q2L2jlt2R71iHClMbx1uIIkKbBGMwGo5c1gFJVArH ArchiDep|" <>
                 ~s(restrict,command="/usr/lib/openssh/sftp-server" #{backups.public_key} ArchiDep),
             "config_dir_perms" => "750 archidep:archidep",
             "server_id_perms" => "640 archidep:archidep",
             "server_id_content" => @server_id,
             "token_perms" => "640 archidep:archidep",
             "token_content" => @server_token,
             "notify_script_perms" => "755 root:root",
             "notify_callback_url" => "#{@api_base_url}/callbacks/servers/${server_id}/up",
             "notify_unit_perms" => "644 root:root",
             "notify_enabled" => "enabled",
             "notify_active" => "inactive",
             "port_listener_perms" => "755 root:root",
             "test_ports_perms" => "755 root:root",
             "sudoers_perms" => "440",
             "app_user_passwordless_sudo" => "root",
             "restic_version" => "restic 0.19.1",
             "restic_perms" => "755 root:root",
             "restic_password_perms" => "640 root:archidep",
             "restic_password_content" => @restic_password,
             "backup_tags_perms" => "644 root:root",
             "backup_tags_content" => "'username:jdoe\\nemail:jane.doe@example.ch\\n'",
             "backup_script_perms" => "755 root:root",
             "backup_service_perms" => "644 root:root",
             "backup_timer_perms" => "644 root:root",
             "backup_timer_enabled" => "enabled",
             "backup_timer_active" => "active",
             "data_dir_perms" => "750 root:archidep",
             "dumps_dir_perms" => "700 root:root",
             "repository_perms" => "750 root:root",
             "repository_config_perms" => "440 root:root",
             "repository_acl" =>
               "user::rwx user:archidep:r-x group::--- mask::r-x other::--- " <>
                 "default:user::rwx default:user:archidep:r-x default:group::--- default:mask::r-x default:other::---",
             "repository_locks_acl" =>
               "user::rwx user:archidep:rwx group::--- mask::rwx other::--- " <>
                 "default:user::rwx default:user:archidep:rwx default:group::--- default:mask::rwx default:other::---",
             # Initialized from the template, so it shares the central
             # repository's chunker parameters.
             "repository_chunker_polynomial" => backups.chunker_polynomial,
             "backup_enabled_perms" => "640 root:archidep"
           }
  end

  test "the real setup.yml is idempotent", %{target: target, backups: backups} do
    # A second run against the already-provisioned host changes nothing, proving
    # every task is genuinely convergent. What only a fresh host needs is
    # skipped: downloading restic, initializing the repository and setting its
    # ACLs.
    rerun = run_setup(target, backups)

    assert List.last(rerun) == {:exit, {:status, 0}}

    assert stats(rerun) == %{
             "changed" => 0,
             "failures" => 0,
             "ignored" => 0,
             "ok" => 25,
             "rescued" => 0,
             "skipped" => 11,
             "unreachable" => 0
           }
  end

  test "the boot-time notify unit sends the server-up callback the app expects", %{target: target} do
    install_curl_shim(target)

    # Drive the real oneshot unit through systemd (as it would fire at boot),
    # not the script directly, so the unit's ExecStart wiring is exercised too.
    UbuntuServerContainer.exec!(target, [
      "systemctl",
      "start",
      "archidep-notify-server-up.service"
    ])

    assert captured_curl(target) == [
             "-vv",
             "-X",
             "POST",
             "-H",
             "Content-Type: application/json",
             "-H",
             "Authorization: Bearer #{@server_token}",
             "#{@api_base_url}/callbacks/servers/#{@server_id}/up"
           ]
  end

  test "the port listener answers the HTTP probe on the ports the server manager checks", %{
    target: target
  } do
    # The exact command `ServerManagerState` runs over SSH, as the app user.
    UbuntuServerContainer.exec!(
      target,
      ["runuser", "-u", "archidep", "--", "sudo", "/usr/local/sbin/test-ports"] ++
        Enum.map(@port_listener_ports, &Integer.to_string/1)
    )

    assert http_status(target, @port_listener_ports) ==
             Map.new(@port_listener_ports, fn port -> {port, "200"} end)
  end

  test "the port listener exits on its own after its timeout", %{target: target} do
    # A port outside the set the provisioning test drives, launched directly
    # with a short timeout so the self-exit is observable without waiting out
    # the 30s `test-ports` uses.
    port = 9999

    UbuntuServerContainer.exec!(target, [
      "bash",
      "-c",
      "/usr/local/bin/port-listener #{port} 5 &>/dev/null &"
    ])

    assert http_status(target, [port]) == %{port => "200"}

    Process.sleep(6_000)

    assert port_status(target, [port]) == %{port => "down"}
  end

  test "the backup service takes a rolling snapshot of the server and its databases", %{
    target: target
  } do
    previous_snapshots = local_snapshots(target)

    # Through systemd, as the timer would start it, so that the unit's wiring is
    # exercised too.
    UbuntuServerContainer.exec!(target, ["systemctl", "start", "archidep-backup.service"])

    # The snapshot's `backup-id` tag is generated; bind it, then assert the
    # whole snapshot.
    assert [%{"backup_id" => backup_id} = snapshot] =
             local_snapshots(target) -- previous_snapshots

    assert snapshot == %{
             "backup_id" => backup_id,
             "hostname" => @server_id,
             "paths" => ["/etc", "/home", "/opt", "/srv", "/var/lib/archidep/dumps"],
             "tags" => [
               "backup-id:<uuid>",
               "email:jane.doe@example.ch",
               "ttl-rolling",
               "username:jdoe"
             ],
             "username" => "root",
             "summary" => [
               "backup_end",
               "backup_start",
               "data_added_packed",
               "total_bytes_processed"
             ]
           }

    assert dump_state(target) == %{
             "dump_perms" => "644 root:root",
             "dump_header" => "-- PostgreSQL database cluster dump"
           }
  end

  test "the course server copies the snapshots over SFTP with the backup key alone", %{
    target: target
  } do
    UbuntuServerContainer.exec!(target, ["systemctl", "start", "archidep-backup.service"])
    local_snapshots = local_snapshots(target)
    assert local_snapshots != []

    # What the key can do: SFTP into the repository, where it can write the
    # locks and nothing else, and no command, whatever it asks to run.
    assert backup_key_access(target) == %{
             "command" => "denied",
             "read_config" => "allowed",
             "write_lock" => "allowed",
             "write_data" => "denied",
             "write_outside" => "denied"
           }

    # The pull's copy, into a central repository of its own here: every local
    # snapshot arrives with its host, tags and summary, and can be matched with
    # the original by its `backup-id` tag.
    UbuntuServerContainer.exec!(target, [
      "bash",
      "-c",
      """
      set -e
      export RESTIC_PASSWORD=#{@central_restic_password}
      rm -rf /tmp/central
      restic --no-cache --repo /tmp/central init
      restic --no-cache --repo /tmp/central copy \\
        --from-repo sftp:archidep@127.0.0.1:/var/lib/archidep/backup \\
        --from-password-file /etc/archidep/restic-password \\
        --option sftp.command='#{@backup_ssh_command} -s sftp'
      """
    ])

    assert Enum.sort(central_snapshots(target)) == Enum.sort(local_snapshots)
  end

  # A freshly booted host can briefly refuse the first SSH connection before
  # sshd is fully serving it; Ansible reports that as unreachable (exit status
  # 4) having run no task. Retry a few times so a transient not-yet-ready
  # connection does not fail the provision — a genuinely unreachable host still
  # fails once the attempts are exhausted. Retrying is safe precisely because an
  # unreachable run changed nothing.
  defp run_setup(target, backups, attempts \\ 3) do
    result =
      @playbook
      |> Runner.run_playbook(target.host, target.port, target.username, setup_vars(backups))
      |> Enum.to_list()

    if attempts > 1 and List.last(result) == {:exit, {:status, 4}} do
      Process.sleep(2_000)
      run_setup(target, backups, attempts - 1)
    else
      result
    end
  end

  defp setup_vars(backups) do
    %{
      "api_base_url" => @api_base_url,
      "app_user_name" => "archidep",
      "app_user_authorized_key" =>
        Enum.join(
          [
            @authorized_key_input,
            ~s(restrict,command="/usr/lib/openssh/sftp-server" #{backups.public_key})
          ],
          "\n"
        ),
      "backup_restic_password" => @restic_password,
      "backup_tags" => @backup_tags,
      "backup_template_repository" => backups.template_repository,
      "server_id" => @server_id,
      "server_token" => @server_token
    }
  end

  # What the course server provides the backups with: the template repository,
  # created from a central repository as the course server creates it, with the
  # real restic image; and the backup key pair. Both live in a temporary
  # directory removed when the module's tests are done. restic runs as the
  # current user, so that the files it creates can be removed afterwards.
  defp create_backup_fixtures! do
    dir =
      Path.join(System.tmp_dir!(), "archidep-backups-#{System.unique_integer([:positive])}")

    File.mkdir_p!(dir)
    ExUnit.Callbacks.on_exit(fn -> File.rm_rf!(dir) end)

    restic!(dir, %{"RESTIC_PASSWORD" => @central_restic_password}, [
      "init",
      "--repo",
      "/backups/central"
    ])

    restic!(
      dir,
      %{
        "RESTIC_PASSWORD" => @restic_password,
        "RESTIC_FROM_PASSWORD" => @central_restic_password
      },
      [
        "init",
        "--repo",
        "/backups/template",
        "--from-repo",
        "/backups/central",
        "--copy-chunker-params"
      ]
    )

    %{"chunker_polynomial" => chunker_polynomial} =
      dir
      |> restic!(%{"RESTIC_PASSWORD" => @restic_password}, [
        "cat",
        "config",
        "--repo",
        "/backups/template"
      ])
      |> Jason.decode!()

    key_file = Path.join(dir, "id_ed25519")

    {_output, 0} =
      System.cmd(
        "ssh-keygen",
        ["-q", "-t", "ed25519", "-N", "", "-C", "ArchiDep backups", "-f", key_file],
        env: [],
        stderr_to_stdout: true
      )

    [type, key | _comment] = key_file |> Kernel.<>(".pub") |> File.read!() |> String.split()

    %{
      template_repository: Path.join(dir, "template"),
      chunker_polynomial: chunker_polynomial,
      private_key: File.read!(key_file),
      public_key: "#{type} #{key}"
    }
  end

  defp restic!(dir, env, args) do
    {uid, 0} = System.cmd("id", ["-u"], env: [])
    {gid, 0} = System.cmd("id", ["-g"], env: [])

    env_args = Enum.flat_map(env, fn {name, value} -> ["--env", "#{name}=#{value}"] end)

    case System.cmd(
           "docker",
           ["run", "--rm", "--user", "#{String.trim(uid)}:#{String.trim(gid)}"] ++
             env_args ++ ["--volume", "#{dir}:/backups", @restic_image, "--no-cache" | args],
           env: []
         ) do
      {output, 0} -> output
      {output, status} -> raise "restic #{Enum.join(args, " ")} exited #{status}: #{output}"
    end
  end

  defp stats(elements) do
    Enum.find_value(elements, fn
      {:event, %{"stats" => %{"archidep" => host_stats}}} -> host_stats
      _other -> nil
    end)
  end

  defp provisioning_error(elements) do
    reason =
      Enum.find_value(elements, fn
        {:event,
         %{"_event" => "v2_runner_on_unreachable", "hosts" => %{"archidep" => %{"msg" => msg}}}} ->
          msg

        {:event, %{"_event" => "v2_runner_on_failed", "hosts" => %{"archidep" => host}}} ->
          inspect(host)

        _other ->
          nil
      end)

    "setup.yml did not complete: #{inspect(List.last(elements))}" <>
      if reason, do: " (#{reason})", else: ""
  end

  defp host_state(target) do
    target
    |> UbuntuServerContainer.exec!(["bash", "-c", @state_script])
    |> parse_state()
  end

  defp dump_state(target) do
    target
    |> UbuntuServerContainer.exec!([
      "bash",
      "-c",
      """
      echo "dump_perms=$(stat -c '%a %U:%G' /var/lib/archidep/dumps/postgresql.sql 2>/dev/null)"
      echo "dump_header=$(sed -n 2p /var/lib/archidep/dumps/postgresql.sql 2>/dev/null)"
      """
    ])
    |> parse_state()
  end

  defp parse_state(output) do
    output
    |> String.split("\n", trim: true)
    |> Map.new(fn line ->
      [key, value] = String.split(line, "=", parts: 2)
      {key, value}
    end)
  end

  defp local_snapshots(target),
    do:
      snapshots(target, [
        "--repo",
        "/var/lib/archidep/backup",
        "--password-file",
        "/etc/archidep/restic-password"
      ])

  defp central_snapshots(target),
    do:
      snapshots(target, ["--repo", "/tmp/central"], %{
        "RESTIC_PASSWORD" => @central_restic_password
      })

  defp snapshots(target, repository_args, env \\ %{}) do
    env_args = Enum.map(env, fn {name, value} -> "#{name}=#{value}" end)

    target
    |> UbuntuServerContainer.exec!(
      ["env"] ++
        env_args ++
        ["python3", "-c", @snapshots_script, "/usr/local/bin/restic", "--no-cache"] ++
        repository_args
    )
    |> Jason.decode!()
  end

  # Each line tries one thing with the backup key and reports whether the
  # server allowed it. `sftp -b` exits non-zero as soon as a command fails. A
  # command run over SSH gets the SFTP server instead, which prints nothing a
  # shell would and exits when its input ends.
  defp backup_key_access(target) do
    sftp =
      "sftp -b - -i #{@backup_private_key_path} -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes archidep@127.0.0.1"

    target
    |> UbuntuServerContainer.exec!([
      "bash",
      "-c",
      """
      outcome() { if "$@" >/dev/null 2>&1; then echo allowed; else echo denied; fi; }
      echo "command=$(if [ "$(#{@backup_ssh_command} echo shell </dev/null 2>/dev/null)" = shell ]; then echo allowed; else echo denied; fi)"
      echo "read_config=$(outcome #{sftp} <<< 'get /var/lib/archidep/backup/config /tmp/config')"
      echo "write_lock=$(outcome #{sftp} <<< $'put /etc/hostname /var/lib/archidep/backup/locks/smoke-test\\nrm /var/lib/archidep/backup/locks/smoke-test')"
      echo "write_data=$(outcome #{sftp} <<< 'put /etc/hostname /var/lib/archidep/backup/data/smoke-test')"
      echo "write_outside=$(outcome #{sftp} <<< 'put /etc/hostname /var/lib/archidep/smoke-test')"
      """
    ])
    |> parse_state()
  end

  defp install_file(target, path, content, mode) do
    encoded = Base.encode64(content)

    UbuntuServerContainer.exec!(target, [
      "bash",
      "-c",
      "echo #{encoded} | base64 -d > #{path} && chmod #{mode} #{path}"
    ])
  end

  defp install_curl_shim(target), do: install_file(target, "/usr/bin/curl", @curl_shim, "+x")

  defp captured_curl(target) do
    target
    |> UbuntuServerContainer.exec!(["cat", "/tmp/curl-invocation"])
    |> String.split("\n", trim: true)
  end

  # The listeners bind in the background, so poll the HTTP probe until every
  # requested port answers (or give up), then return the whole map for a single
  # equality assertion.
  defp http_status(target, ports, attempts \\ 20) do
    status = probe_http(target, ports)

    if attempts <= 1 or Enum.all?(status, fn {_port, code} -> code == "200" end) do
      status
    else
      Process.sleep(250)
      http_status(target, ports, attempts - 1)
    end
  end

  defp probe_http(target, ports) do
    target
    |> UbuntuServerContainer.exec!(
      ["python3", "-c", @http_probe_script] ++ Enum.map(ports, &Integer.to_string/1)
    )
    |> String.split("\n", trim: true)
    |> Map.new(fn line ->
      [port, code] = String.split(line, "=", parts: 2)
      {String.to_integer(port), code}
    end)
  end

  defp port_status(target, ports) do
    checks =
      Enum.map_join(ports, "\n", fn port ->
        hex = port |> Integer.to_string(16) |> String.upcase() |> String.pad_leading(4, "0")

        ~s(if grep -qiE " [0-9A-F]{8}:#{hex} [0-9A-F]{8}:0000 0A" /proc/net/tcp /proc/net/tcp6 2>/dev/null; then echo "#{port}=listening"; else echo "#{port}=down"; fi)
      end)

    target
    |> UbuntuServerContainer.exec!(["bash", "-c", checks])
    |> String.split("\n", trim: true)
    |> Map.new(fn line ->
      [port, state] = String.split(line, "=", parts: 2)
      {String.to_integer(port), state}
    end)
  end
end
