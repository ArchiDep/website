defmodule ArchiDep.Config do
  @moduledoc """
  This module retrieves configuration values for the application from the
  environment and the application configuration, applying appropriate precedence
  rules: values from environment variables always take precedence over
  application values.
  """

  import Bitwise
  alias ArchiDep.Config.ConfigError
  alias ArchiDep.Config.ConfigValue
  alias ArchiDep.Repo
  require Logger

  @supported_ssh_key_types ["ecdsa", "ed25519", "rsa"]

  @doc """
  Validates and logs the current configuration of the application.
  """
  @spec start!() :: :ok
  def start! do
    auth_config = Application.fetch_env!(:archidep, :auth)

    servers_config = Application.fetch_env!(:archidep, :servers)
    ssh_private_key_file = servers_config[:ssh_private_key_file]

    case validate_ssh_private_key_file(ssh_private_key_file) do
      {:ok, ^ssh_private_key_file} ->
        :ok

      {:error, reason} ->
        raise ConfigError,
              "SSH private key file #{inspect(ssh_private_key_file)} is invalid: #{reason}"
    end

    repo_config = Application.fetch_env!(:archidep, Repo)

    safe_repo_url =
      repo_config
      |> Keyword.fetch!(:url)
      |> URI.new!()
      |> then(fn
        %URI{userinfo: userinfo} = uri when is_binary(userinfo) ->
          %URI{uri | userinfo: String.replace(userinfo, ~r/:.+/, "**********")}

        uri_without_userinfo ->
          uri_without_userinfo
      end)

    sentry_dsn =
      case Application.get_env(:sentry, :dsn) do
        nil -> "not configured"
        _dsn -> "enabled"
      end

    Logger.info(~s"""
    Configuration
    /
    |-> Authentication
    |   \\-> Switch edu-ID root users: #{inspect(auth_config[:root_users][:switch_edu_id])}
    |-> Sentry: #{sentry_dsn}
    |-> Servers
    |   |-> Backups
    |   |   |-> SSH public key: #{inspect(servers_config[:backups][:ssh_public_key])}
    |   |   |-> Template repository: #{inspect(servers_config[:backups][:template_repository])}
    |   |   \\-> Server list file: #{inspect(servers_config[:backups][:server_list_file])}
    |   |-> SSH connection timeout: #{inspect(servers_config[:connection_timeout])}
    |   |-> SSH private key file: #{inspect(ssh_private_key_file)}
    |   |-> SSH public key: #{inspect(servers_config[:ssh_public_key])}
    |   \\-> Track: #{inspect(servers_config[:track_on_boot])}
    \\-> Repository
        |-> URL: #{inspect(URI.to_string(safe_repo_url))}
        |-> Pool size: #{inspect(repo_config[:pool_size])}
        \\-> Socket options: #{inspect(repo_config[:socket_options])}
    """)

    :ok
  end

  @doc """
  Read the dynamic application authentication configuration.
  """
  @spec auth(%{String.t() => String.t()}, keyword) :: keyword
  def auth(env \\ System.get_env(), default_config \\ Application.fetch_env!(:archidep, :auth)) do
    [
      root_users: [switch_edu_id: app_root_users(env, default_config)]
    ]
  end

  defp app_root_users(env, default_config),
    do:
      "Application root users"
      |> ConfigValue.new()
      |> ConfigValue.format(
        "It must be a comma-separated list of emails or swissEduPersonUniqueID of switch edu-ID users."
      )
      |> ConfigValue.env_var(
        env,
        "ARCHIDEP_AUTH_SWITCH_EDU_ID_ROOT_USERS",
        &parse_comma_separated_list/1
      )
      |> ConfigValue.default_to(default_config, [:root_users, :switch_edu_id])
      |> ConfigValue.validate(&validate_string_list!/1)
      |> ConfigValue.required_value()

  @doc """
  Read the dynamic Sentry configuration.
  """
  @spec sentry(%{String.t() => String.t()}, keyword) :: keyword
  def sentry(
        env \\ System.get_env(),
        default_config \\ Application.get_all_env(:sentry)
      ) do
    [
      dsn:
        "Sentry DSN"
        |> ConfigValue.new()
        |> ConfigValue.env_var(env, "ARCHIDEP_SENTRY_DSN")
        |> ConfigValue.default_to(default_config, :dsn)
        |> ConfigValue.optional_value()
    ]
  end

  @doc """
  Read the dynamic application configuration for server-related functionality.
  """
  @spec servers(%{String.t() => String.t()}, keyword) :: keyword
  def servers(
        env \\ System.get_env(),
        default_config \\ Application.fetch_env!(:archidep, :servers)
      ) do
    [
      api_base_url: api_base_url(env, default_config),
      backups: backups(env, default_config),
      ssh_private_key_file: ssh_private_key_file(env, default_config),
      ssh_public_key: ssh_public_key(env, default_config)
    ]
  end

  # The backups of the students' servers are optional, so that development and
  # test environments work without them. The key, the password and the template
  # repository are what the setup playbook installs the backups with, and one of
  # them is useless without the others, so they are given all together or not
  # at all. The server list is written independently of them.
  defp backups(env, default_config) do
    backups =
      [
        ssh_public_key: backups_ssh_public_key(env, default_config),
        restic_password: backups_restic_password(env, default_config),
        template_repository: backups_template_repository(env, default_config),
        server_list_file: backups_server_list_file(env, default_config)
      ]

    installation_keys = [:ssh_public_key, :restic_password, :template_repository]
    unset = Enum.filter(installation_keys, &is_nil(backups[&1]))

    if unset != [] and unset != installation_keys do
      raise ConfigError,
            "Backups are partially configured: #{Enum.join(unset, ", ")} must also be set.\n" <>
              "The SSH public key, the restic password and the template repository of the backups must be set together, or not at all."
    end

    backups
  end

  defp backups_ssh_public_key(env, default_config),
    do:
      "Backups SSH public key"
      |> ConfigValue.new()
      |> ConfigValue.format("It must be an SSH public key.")
      |> ConfigValue.env_var(env, "ARCHIDEP_SERVERS_BACKUPS_SSH_PUBLIC_KEY")
      |> ConfigValue.default_to(default_config, [:backups, :ssh_public_key])
      |> ConfigValue.validate(&validate_single_line!/1)
      |> ConfigValue.optional_value()

  # Validated apart from the other values, whose error messages include the
  # invalid value: this one is a secret.
  defp backups_restic_password(env, default_config) do
    password =
      "Backups restic password"
      |> ConfigValue.new()
      |> ConfigValue.env_var(env, "ARCHIDEP_SERVERS_BACKUPS_RESTIC_PASSWORD")
      |> ConfigValue.default_to(default_config, [:backups, :restic_password])
      |> ConfigValue.optional_value()

    if is_binary(password) and not validate_single_line!(password) do
      raise ConfigError,
            "Backups restic password is invalid.\nIt must be a non-blank string on a single line."
    end

    password
  end

  defp backups_template_repository(env, default_config),
    do:
      "Backups template repository"
      |> ConfigValue.new()
      |> ConfigValue.format(
        "It must be the absolute path to the directory of the restic repository the students' repositories are initialized from."
      )
      |> ConfigValue.env_var(env, "ARCHIDEP_SERVERS_BACKUPS_TEMPLATE_REPOSITORY")
      |> ConfigValue.default_to(default_config, [:backups, :template_repository])
      |> ConfigValue.validate(&validate_absolute_path!/1)
      |> ConfigValue.optional_value()

  defp backups_server_list_file(env, default_config),
    do:
      "Backups server list file"
      |> ConfigValue.new()
      |> ConfigValue.format(
        "It must be the absolute path to the file the list of servers to back up is written to."
      )
      |> ConfigValue.env_var(env, "ARCHIDEP_SERVERS_BACKUPS_SERVER_LIST_FILE")
      |> ConfigValue.default_to(default_config, [:backups, :server_list_file])
      |> ConfigValue.validate(&validate_absolute_path!/1)
      |> ConfigValue.optional_value()

  defp api_base_url(env, default_config),
    do:
      "API base URL"
      |> ConfigValue.new()
      |> ConfigValue.format(
        ~S|It must be the base URL of the ArchiDep API, e.g. "https://archidep.ch/api".|
      )
      |> ConfigValue.env_var(env, "ARCHIDEP_SERVERS_API_BASE_URL")
      |> ConfigValue.default_to(default_config, :api_base_url)
      |> ConfigValue.validate(&validate_http_url!/1)
      |> ConfigValue.required_value()

  defp ssh_private_key_file(env, default_config),
    do:
      "SSH private key file"
      |> ConfigValue.new()
      |> ConfigValue.format(
        ~S|It must be the path to a readable file containing an SSH private key. The file must have a standard name (e.g. "id_ed25519").|
      )
      |> ConfigValue.env_var(env, "ARCHIDEP_SERVERS_SSH_PRIVATE_KEY_FILE")
      |> ConfigValue.default_to(default_config, :ssh_private_key_file)
      |> ConfigValue.validate_result(&validate_ssh_private_key_file/1)
      |> ConfigValue.required_value()

  defp ssh_public_key(env, default_config),
    do:
      "SSH public key"
      |> ConfigValue.new()
      |> ConfigValue.format("It must be an SSH public key.")
      |> ConfigValue.env_var(env, "ARCHIDEP_SERVERS_SSH_PUBLIC_KEY")
      |> ConfigValue.default_to(default_config, :ssh_public_key)
      |> ConfigValue.required_value()

  @doc """
  Read the dynamic persistence repository configuration.
  """
  @spec repo(%{String.t() => String.t()}, keyword) :: keyword
  def repo(env \\ System.get_env(), default_config \\ Application.fetch_env!(:archidep, Repo)) do
    opts = [
      pool_size: repo_pool_size(env, default_config),
      # ssl: true,
      socket_options: repo_socket_options(env, default_config),
      url: repo_url(env, default_config)
    ]

    Keyword.reject(opts, fn {_key, value} -> is_nil(value) end)
  end

  defp repo_pool_size(env, default_config),
    do:
      "Repo pool size"
      |> ConfigValue.new()
      |> ConfigValue.format("It must be an integer between 1 and 100.")
      |> ConfigValue.env_var(env, "ARCHIDEP_REPO_POOL_SIZE", &parse_integer/1)
      |> ConfigValue.default_to(default_config, :pool_size)
      |> ConfigValue.validate(&validate_integer!(&1, 1, 100))
      |> ConfigValue.optional_value()

  defp repo_socket_options(env, default_config),
    do:
      Keyword.get(default_config, :socket_options, []) ++
        (if "Repo IPv6 flag"
            |> ConfigValue.new()
            |> ConfigValue.format(~s/It must be a boolean, e.g. "true" or "false"./)
            |> ConfigValue.env_var(env, "ARCHIDEP_REPO_IPV6", &parse_boolean/1)
            |> ConfigValue.optional_value() do
           [:inet6]
         else
           []
         end)

  defp repo_url(env, default_config),
    do:
      "Repo URL"
      |> ConfigValue.new()
      |> ConfigValue.format(
        ~s|It must be an Ecto database URL with the "ecto://" scheme, for example:\n\n    ecto://<user>:<password>@<host>:<port>/<database>|
      )
      |> ConfigValue.env_var(env, "ARCHIDEP_REPO_URL")
      |> ConfigValue.default_to(default_config, :url)
      |> ConfigValue.validate(&validate_ecto_url!/1)
      |> ConfigValue.required_value()

  defp parse_boolean(value) when is_binary(value) do
    cond do
      String.match?(value, ~r/^(?:1|y|yes|t|true)$/) ->
        {:ok, true}

      String.match?(value, ~r/(?:0|n|no|f|false)$/) ->
        {:ok, false}

      true ->
        :error
    end
  end

  defp parse_integer(value) when is_binary(value) do
    case Integer.parse(value) do
      {parsed, ""} -> {:ok, parsed}
      _anything_else -> :error
    end
  end

  defp parse_comma_separated_list(value) when is_binary(value),
    do:
      value
      |> String.split(",")
      |> Enum.reduce_while([], fn part, acc ->
        case String.trim(part) do
          "" -> {:halt, {:error, "Blank string in comma-separated list"}}
          trimmed_part -> {:cont, [trimmed_part | acc]}
        end
      end)
      |> then(fn
        list when is_list(list) -> {:ok, Enum.reverse(list)}
        {:error, reason} -> {:error, reason}
      end)

  defp validate_integer!(value, min, max)
       when is_integer(value) and is_integer(min) and is_integer(max) and min <= max and
              value >= min and value <= max,
       do: true

  defp validate_integer!(_value, min, max)
       when is_integer(min) and is_integer(max) and min <= max,
       do: false

  defp validate_ecto_url!(value) when is_binary(value) do
    case URI.new(value) do
      {:ok, %URI{host: host, path: path, scheme: "ecto"}}
      when is_binary(host) and is_binary(path) and path != "/" ->
        true

      _anything_else ->
        false
    end
  end

  defp validate_http_url!(value) when is_binary(value) do
    case URI.new(value) do
      {:ok, %URI{scheme: scheme, host: host, path: path}}
      when scheme in ["http", "https"] and is_binary(host) and is_binary(path) and path != "/" ->
        true

      _anything_else ->
        false
    end
  end

  defp validate_ssh_private_key_file(path) do
    case File.stat(path) do
      {:ok, stat} ->
        case {Path.basename(path), stat.type, stat.access, stat.mode &&& 0o077} do
          {"id_" <> type, :regular, permission, 0}
          when type in @supported_ssh_key_types and permission in [:read, :read_write] ->
            {:ok, path}

          {"id_" <> type, :regular, permission, _any_other_mode}
          when type in @supported_ssh_key_types and permission in [:read, :read_write] ->
            {:error, "the file must not be accessible by group or others"}

          {"id_" <> type, :regular, _any_other_permission, _mode}
          when type in @supported_ssh_key_types ->
            {:error, "the file is not readable"}

          {_any_other_name, :regular, _any_permission, _mode} ->
            {:error,
             ~s(the file name is not a standard SSH private key name such as "id_ed25519")}

          _not_a_directory ->
            {:error, "the path is not a regular file"}
        end

      {:error, reason} ->
        {:error, "the file could not be read (#{List.to_string(:file.format_error(reason))})"}
    end
  end

  defp validate_single_line!(value) when is_binary(value),
    do: String.trim(value) != "" and not String.contains?(value, ["\n", "\r"])

  defp validate_absolute_path!(value) when is_binary(value),
    do: Path.type(value) == :absolute

  defp validate_string_list!(list) when is_list(list),
    do: Enum.all?(list, fn part -> is_binary(part) and String.trim(part) != "" end)
end
