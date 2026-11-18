defmodule ArchiDep.Servers.Backups.ServerListWriter do
  @moduledoc """
  Writes the list of the servers to back up (see
  `ArchiDep.Servers.Backups.server_list/1`) to a JSON file when it starts, then
  at a fixed interval, for the course server to read. The servers are those
  currently tracked, so the servers of a class that has ended drop out of it.

  The list is rewritten on a timer rather than on each change of a server, which
  keeps this to a single process with no subscriptions: the course server only
  reads it twice a day, so a list a few minutes stale does no harm. Each version
  is written to a temporary file which is then moved into place, so that a
  reader never sees half of one.

  A failure to write the list is logged and retried at the next interval rather
  than crashing the process, since nothing else depends on it.
  """

  use GenServer

  alias ArchiDep.Servers.Backups
  alias ArchiDep.Servers.Schemas.Server
  require Logger

  @default_interval :timer.minutes(5)

  @type option ::
          {:file, String.t()}
          | {:interval, pos_integer()}
          | {:list_servers, (-> list(Server.t()))}
          | {:name, GenServer.name()}

  @doc """
  Starts the writer. The `:file` option is required. `:interval` is the time
  between two writes in milliseconds, and `:list_servers` a function returning
  the servers to write, the currently tracked servers by default.
  """
  @spec start_link(list(option())) :: GenServer.on_start()
  def start_link(opts) do
    {name, opts} = Keyword.pop(opts, :name, __MODULE__)
    GenServer.start_link(__MODULE__, opts, name: name)
  end

  @impl GenServer
  def init(opts) do
    state = %{
      file: Keyword.fetch!(opts, :file),
      interval: Keyword.get(opts, :interval, @default_interval),
      list_servers: Keyword.get(opts, :list_servers, &list_active_servers/0)
    }

    {:ok, state, {:continue, :write}}
  end

  @impl GenServer
  def handle_continue(:write, state) do
    write(state)
    {:noreply, state}
  end

  @impl GenServer
  def handle_info(:write, state) do
    write(state)
    {:noreply, state}
  end

  defp write(%{file: file, interval: interval, list_servers: list_servers}) do
    Process.send_after(self(), :write, interval)

    try do
      servers = list_servers.()
      tmp_file = "#{file}.tmp"
      File.write!(tmp_file, Jason.encode_to_iodata!(Backups.server_list(servers), pretty: true))
      File.rename!(tmp_file, file)
      Logger.debug("Wrote the list of #{length(servers)} server(s) to back up to #{file}")
    rescue
      error ->
        Logger.error(
          "Could not write the list of servers to back up to #{file}: #{Exception.message(error)}"
        )
    end
  end

  defp list_active_servers, do: Server.list_active_servers(DateTime.utc_now())
end
