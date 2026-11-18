defmodule ArchiDep.Servers.BackupsTest do
  use ExUnit.Case, async: true

  import ArchiDep.Support.ServersFactory
  alias ArchiDep.Servers.Backups

  doctest Backups

  @installation %{
    ssh_public_key:
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOTXPQxfIQXNiZP8ikRtzuzHRNhhQjDNFJxFOjqL3u4+",
    restic_password: "secret",
    template_repository: "/var/lib/archidep/student-backups/template"
  }

  describe "installation/0" do
    test "is not configured in the test environment" do
      assert Backups.installation() == nil
    end
  end

  describe "server_list_file/0" do
    test "is not configured in the test environment" do
      assert Backups.server_list_file() == nil
    end
  end

  describe "setup_playbook_vars/2" do
    test "adds the SFTP-only backup key and the variables of the backup tasks" do
      member = build(:server_group_member, username: "jdoe", email: "jane.doe@example.ch")
      server = build(:server, owner: build(:server_owner, group_member: member))

      assert Backups.setup_playbook_vars(@installation, server) == {
               [
                 ~s(restrict,command="/usr/lib/openssh/sftp-server" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOTXPQxfIQXNiZP8ikRtzuzHRNhhQjDNFJxFOjqL3u4+)
               ],
               %{
                 "backup_restic_password" => "secret",
                 "backup_tags" => ["username:jdoe", "email:jane.doe@example.ch"],
                 "backup_template_repository" => "/var/lib/archidep/student-backups/template"
               }
             }
    end

    test "leaves out the tags of a value that restic or the tags file would split" do
      for {username, email, tags} <- [
            {"jdoe", "jane,doe@example.ch", ["username:jdoe"]},
            {"jdoe", "jane\ndoe@example.ch", ["username:jdoe"]},
            {nil, "jane.doe@example.ch", ["email:jane.doe@example.ch"]},
            {"", "jane.doe@example.ch", ["email:jane.doe@example.ch"]}
          ] do
        member = build(:server_group_member, username: username, email: email)
        server = build(:server, owner: build(:server_owner, group_member: member))

        assert Backups.setup_playbook_vars(@installation, server) == {
                 [
                   ~s(restrict,command="/usr/lib/openssh/sftp-server" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOTXPQxfIQXNiZP8ikRtzuzHRNhhQjDNFJxFOjqL3u4+)
                 ],
                 %{
                   "backup_restic_password" => "secret",
                   "backup_tags" => tags,
                   "backup_template_repository" => "/var/lib/archidep/student-backups/template"
                 }
               }
      end
    end

    test "tags nothing but the TTL for a server whose owner is not a student" do
      server = build(:server, owner: build(:server_owner, group_member: nil))

      assert Backups.setup_playbook_vars(@installation, server) == {
               [
                 ~s(restrict,command="/usr/lib/openssh/sftp-server" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOTXPQxfIQXNiZP8ikRtzuzHRNhhQjDNFJxFOjqL3u4+)
               ],
               %{
                 "backup_restic_password" => "secret",
                 "backup_tags" => [],
                 "backup_template_repository" => "/var/lib/archidep/student-backups/template"
               }
             }
    end

    test "adds nothing without an installation" do
      assert Backups.setup_playbook_vars(nil, build(:server)) == {[], %{}}
    end
  end

  describe "server_list/1" do
    test "lists what the course server needs to connect to each server and tell whose it is" do
      member =
        build(:server_group_member,
          name: "Jane Doe",
          username: "jdoe",
          email: "jane.doe@example.ch"
        )

      student_server =
        build(:server,
          ip_address: %Postgrex.INET{address: {192, 0, 2, 1}},
          ssh_port: 2222,
          app_username: "archidep",
          ssh_host_keys: "ssh-ed25519 AAAA1\nssh-rsa AAAA2",
          group: build(:server_group, name: "Media Engineering 2026"),
          owner: build(:server_owner, group_member: member)
        )

      teacher_server =
        build(:server,
          ip_address: %Postgrex.INET{address: {198, 51, 100, 2}},
          ssh_port: nil,
          app_username: "teacher",
          ssh_host_keys: "ssh-ed25519 AAAA3",
          group: build(:server_group, name: "Teachers"),
          owner: build(:server_owner, group_member: nil)
        )

      assert Backups.server_list([student_server, teacher_server]) == [
               %{
                 "server_id" => student_server.id,
                 "ip_address" => "192.0.2.1",
                 "ssh_port" => 2222,
                 "app_username" => "archidep",
                 "ssh_host_keys" => ["ssh-ed25519 AAAA1", "ssh-rsa AAAA2"],
                 "class_name" => "Media Engineering 2026",
                 "student" => %{
                   "name" => "Jane Doe",
                   "username" => "jdoe",
                   "email" => "jane.doe@example.ch"
                 }
               },
               %{
                 "server_id" => teacher_server.id,
                 "ip_address" => "198.51.100.2",
                 "ssh_port" => 22,
                 "app_username" => "teacher",
                 "ssh_host_keys" => ["ssh-ed25519 AAAA3"],
                 "class_name" => "Teachers",
                 "student" => nil
               }
             ]
    end

    test "is empty without servers" do
      assert Backups.server_list([]) == []
    end
  end
end
