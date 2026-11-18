defmodule ArchiDep.Servers.Supervisor do
  @moduledoc """
  Supervisor for the servers context.
  """

  use Supervisor

  alias ArchiDep.Servers.Backups
  alias ArchiDep.Servers.Backups.ServerListWriter

  @spec start_link(term()) :: Supervisor.on_start()
  def start_link(_init_arg), do: Supervisor.start_link(__MODULE__, nil, name: __MODULE__)

  @impl Supervisor
  def init(nil) do
    children =
      [
        {ArchiDep.Servers.Ansible.Pipeline.AnsiblePipelineSupervisor,
         ArchiDep.Servers.Ansible.Pipeline},
        ArchiDep.Servers.ServerTracking.ServerDynamicSupervisor,
        {ArchiDep.Servers.ServerTracking.ServersOrchestrator, ArchiDep.Servers.Ansible.Pipeline}
      ] ++ server_list_writer(Backups.server_list_file())

    Supervisor.init(children, strategy: :rest_for_one)
  end

  # Last, so that under `rest_for_one` a restart of the writer restarts nothing
  # else.
  defp server_list_writer(nil), do: []

  defp server_list_writer(file),
    do: [{ServerListWriter, file: file}]
end
