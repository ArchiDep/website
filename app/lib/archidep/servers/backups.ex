defmodule ArchiDep.Servers.Backups do
  @moduledoc """
  The part of the backups of the students' servers that this application is
  responsible for: what the setup playbook needs to install them on a server,
  and the list of the servers to back up, which the course server reads to pull
  their backups into its central repository. The central repository and the pull
  belong to the course server, not to this application.

  Backups are optional. Without their configuration (see
  `ArchiDep.Config.servers/2`), the setup playbook installs nothing and no list
  is written.
  """

  alias ArchiDep.Servers.Schemas.Server
  alias ArchiDep.Servers.Schemas.ServerGroup
  alias ArchiDep.Servers.Schemas.ServerGroupMember
  alias ArchiDep.Servers.Schemas.ServerOwner

  # The backup key can do nothing but read and write files over SFTP as the
  # application user: the command is forced, whatever the client asks to run,
  # and `restrict` denies forwarding, agents and terminals.
  @sftp_only_options ~s(restrict,command="/usr/lib/openssh/sftp-server")

  @typedoc """
  What the setup playbook installs the backups with: the public key the course
  server pulls the backups with, the password of the server's local restic
  repository, and the path, on this application's side, of the template
  repository the local repository is initialized from.
  """
  @type installation :: %{
          ssh_public_key: String.t(),
          restic_password: String.t(),
          template_repository: String.t()
        }

  @doc """
  Returns the configured installation of the backups, or `nil` if backups are
  not configured.
  """
  @spec installation() :: installation() | nil
  def installation do
    case backups_config() do
      %{ssh_public_key: nil} ->
        nil

      %{
        ssh_public_key: ssh_public_key,
        restic_password: restic_password,
        template_repository: template_repository
      } ->
        %{
          ssh_public_key: ssh_public_key,
          restic_password: restic_password,
          template_repository: template_repository
        }
    end
  end

  @doc """
  Returns the path of the file the list of servers to back up is written to, or
  `nil` if no list is to be written.
  """
  @spec server_list_file() :: String.t() | nil
  def server_list_file, do: backups_config().server_list_file

  @doc """
  Returns what the backups add to the variables of the setup playbook for a
  server: the authorized key lines to install for the application user, and the
  variables of the backup tasks. Without an installation, there are none of
  either, and the playbook skips its backup tasks.

  ## Examples

      iex> alias ArchiDep.Servers.Backups
      iex> Backups.setup_playbook_vars(nil, %ArchiDep.Servers.Schemas.Server{})
      {[], %{}}
  """
  @spec setup_playbook_vars(installation() | nil, Server.t()) ::
          {list(String.t()), %{String.t() => term()}}
  def setup_playbook_vars(nil, _server), do: {[], %{}}

  def setup_playbook_vars(
        %{
          ssh_public_key: ssh_public_key,
          restic_password: restic_password,
          template_repository: template_repository
        },
        server
      ),
      do: {
        ["#{@sftp_only_options} #{ssh_public_key}"],
        %{
          "backup_restic_password" => restic_password,
          "backup_tags" => snapshot_tags(server),
          "backup_template_repository" => template_repository
        }
      }

  @doc """
  Returns the entries of the list of servers to back up, one per server, with
  what the course server needs to connect to it and to tell whose it is.
  """
  @spec server_list(list(Server.t())) :: list(map())
  def server_list(servers) when is_list(servers), do: Enum.map(servers, &server_list_entry/1)

  # The tags every snapshot of the server carries besides its TTL, so that the
  # snapshots in the central repository can be told apart by student rather
  # than only by server ID. restic splits a tag on commas, and the server writes
  # the tags one per line, so a value containing either is left out rather than
  # turned into tags it was not meant to be.
  defp snapshot_tags(server) do
    case server do
      %Server{owner: %ServerOwner{group_member: %ServerGroupMember{} = member}} ->
        [{"username", member.username}, {"email", member.email}]
        |> Enum.filter(fn {_name, value} -> valid_tag_value?(value) end)
        |> Enum.map(fn {name, value} -> "#{name}:#{value}" end)

      _server_without_member ->
        []
    end
  end

  defp valid_tag_value?(value),
    do: is_binary(value) and value != "" and not String.contains?(value, [",", "\n", "\r"])

  defp server_list_entry(
         %Server{
           ip_address: ip_address,
           group: %ServerGroup{name: class_name},
           owner: %ServerOwner{group_member: member}
         } = server
       ),
       do: %{
         "server_id" => server.id,
         "ip_address" => ip_address.address |> :inet.ntoa() |> List.to_string(),
         "ssh_port" => server.ssh_port || 22,
         "app_username" => server.app_username,
         "ssh_host_keys" => String.split(server.ssh_host_keys || "", "\n", trim: true),
         "class_name" => class_name,
         "student" => student(member)
       }

  defp student(nil), do: nil

  defp student(%ServerGroupMember{name: name, username: username, email: email}),
    do: %{"name" => name, "username" => username, "email" => email}

  defp backups_config,
    do:
      :archidep
      |> Application.fetch_env!(:servers)
      |> Keyword.get(:backups)
      |> Kernel.||([])
      |> Map.new()
      |> then(
        &Map.merge(
          %{
            ssh_public_key: nil,
            restic_password: nil,
            template_repository: nil,
            server_list_file: nil
          },
          &1
        )
      )
end
