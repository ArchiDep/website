defmodule ArchiDep.Servers.Backups.ServerListWriterTest do
  use ExUnit.Case, async: true

  import ArchiDep.Support.ServersFactory
  import ExUnit.CaptureLog
  alias ArchiDep.Servers.Backups
  alias ArchiDep.Servers.Backups.ServerListWriter

  @moduletag :tmp_dir

  test "writes the list of servers when it starts, and replaces it at each write", %{
    test: test,
    tmp_dir: tmp_dir
  } do
    file = Path.join(tmp_dir, "servers.json")
    first_servers = [build(:server, group: build(:server_group), owner: build(:server_owner))]
    next_servers = [build(:server, group: build(:server_group), owner: build(:server_owner))]
    {:ok, lists} = Agent.start_link(fn -> [first_servers, next_servers] end)

    # An interval long enough never to elapse during the test: the writes are
    # triggered by hand, and a synchronous call to the process after each one
    # returns once it is done.
    pid =
      start_supervised!(
        {ServerListWriter,
         file: file,
         interval: :timer.hours(1),
         list_servers: fn ->
           Agent.get_and_update(lists, fn [current | rest] -> {current, rest} end)
         end,
         name: test}
      )

    :sys.get_state(pid)
    assert file |> File.read!() |> Jason.decode!() == Backups.server_list(first_servers)

    send(pid, :write)
    :sys.get_state(pid)
    assert file |> File.read!() |> Jason.decode!() == Backups.server_list(next_servers)

    # The temporary file each version is written to is moved into place.
    assert File.ls!(tmp_dir) == ["servers.json"]
  end

  test "writes the list again after each interval", %{test: test, tmp_dir: tmp_dir} do
    test_pid = self()

    start_supervised!(
      {ServerListWriter,
       file: Path.join(tmp_dir, "servers.json"),
       interval: 10,
       list_servers: fn ->
         send(test_pid, :listed)
         []
       end,
       name: test}
    )

    assert_receive :listed
    assert_receive :listed
    assert_receive :listed
  end

  test "goes on writing after a failed write", %{test: test, tmp_dir: tmp_dir} do
    file = Path.join([tmp_dir, "missing", "servers.json"])
    test_pid = self()

    # The failure is logged; capturing the log keeps it out of the test output.
    capture_log(fn ->
      pid =
        start_supervised!(
          {ServerListWriter,
           file: file,
           interval: 10,
           list_servers: fn ->
             send(test_pid, :listed)
             []
           end,
           name: test}
        )

      assert_receive :listed
      assert_receive :listed
      assert Process.alive?(pid)
    end)

    assert File.ls!(tmp_dir) == []
  end
end
