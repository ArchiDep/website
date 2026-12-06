defmodule ArchiDep.CourseSite.ArchivesTest do
  use ExUnit.Case, async: true

  alias ArchiDep.CourseSite.Archives
  alias ArchiDep.CourseSite.DocumentRef
  alias ArchiDep.CourseSite.Material
  alias ArchiDep.CourseSite.PageRef
  alias ArchiDep.CourseSite.Structure
  alias ArchiDep.CourseSite.Structure.Chapter
  alias ArchiDep.CourseSite.Structure.Cheatsheet

  # `course/archives` holds one manifest per edition, and the two are read
  # differently here. 2026 is the edition being taught: its manifest is written
  # again whenever the material moves, so it records the course exactly as it
  # stands and every page of it answers for itself. 2025 is finished, so its
  # manifest is the course written back into the shape it had then —
  # @path_in_2025 says where a page was published, and pages_of_2025/0 puts them
  # in the order that manifest lists them.
  @current_edition "2026"

  # Some of the pages 2025 published are published at another path now: "Shell
  # Scripting" was chapter 102 and is a cheatsheet, which moved the three
  # chapters that followed it up one number; the graded exercise, which 2025
  # named after the application it had students deploy, is named for what it is;
  # "Guess It" answers for "PHP Todolist", on the application that replaced it;
  # the reverse proxy deployment of that application, which 2025 named after
  # PHP-FPM, took the Revolutionary Product's number; and the Revolutionary
  # Product traded the number it was given then with FibScale's, whose exercise
  # is now named after Brewscale, the application that replaced it, as is the
  # exercise that containerizes it; and the Docker Deployment and Managed
  # Deployment sections traded their numbers. Every other page is still published
  # at the path 2025 knew it by.
  @shell_scripting {:cheatsheet, "shell-scripting"}
  @path_in_2025 %{
    "/course/701-docker/" => "/course/801-docker/",
    "/course/701-docker/slides/" => "/course/801-docker/slides/",
    "/course/702-docker-brewscale/" => "/course/802-docker-fibscale/",
    "/course/703-docker-isolation/" => "/course/803-docker-isolation/",
    "/course/705-docker-compose/" => "/course/804-docker-compose/",
    "/course/705-docker-compose/slides/" => "/course/804-docker-compose/slides/",
    "/course/706-docker-compose-deployment/" => "/course/805-docker-compose-deployment/",
    "/course/801-paas/" => "/course/701-paas/",
    "/course/802-github-pages-deployment/" => "/course/702-github-pages-deployment/",
    "/course/803-netlify-static-deployment/" => "/course/703-netlify-static-deployment/",
    "/course/804-render-deployment/" => "/course/704-render-deployment/",
    "/cheatsheets/shell-scripting/" => "/course/102-shell-scripting/",
    "/course/102-hello-shell/" => "/course/103-hello-shell/",
    "/course/103-ssh/" => "/course/104-ssh/",
    "/course/103-ssh/slides/" => "/course/104-ssh/slides/",
    "/course/104-hello-ssh/" => "/course/105-hello-ssh/",
    "/course/205-guessit/" => "/course/205-php-todolist/",
    "/course/511-nginx-reverse-proxy-deployment/" => "/course/512-nginx-php-fpm-deployment/",
    "/course/512-brewscale-deployment/" => "/course/515-fibscale-deployment/",
    "/course/515-revprod-deployment/" => "/course/511-revprod-deployment/",
    "/course/603-graded-deployment/" => "/course/603-floodit-deployment/"
  }
  # The Basic Deployment section was reordered after 2025, so it is not written
  # back from the course's order but listed as 2025 published it, each page
  # paired with the path of the page that answers for it now. "Linux" was a
  # deck of its own and became part of the deck of "Cloud Computing"; "Unix
  # Pipeline" became "Unix plumbing". The pages the section has gained since,
  # the "Cloud Computing" subject among them, are not in it.
  @basic_deployment_in_2025 [
    {"/course/401-cloud-computing/slides/", "/course/401-cloud-computing/slides/"},
    {"/course/402-run-virtual-server/", "/course/404-run-virtual-server/"},
    {"/course/403-linux/slides/", "/course/401-cloud-computing/slides/"},
    {"/course/404-unix-basics/", "/course/402-unix-basics/"},
    {"/course/405-permissions/", "/course/403-permissions/"},
    {"/course/406-unix-processes/", "/course/408-unix-processes/"},
    {"/course/407-pipeline/", "/course/409-unix-plumbing/"},
    {"/course/408-unix-networking/", "/course/406-unix-networking/"},
    {"/course/408-unix-networking/slides/", "/course/406-unix-networking/slides/"},
    {"/course/409-tcp/", "/course/407-tcp/"},
    {"/course/410-sftp-deployment/", "/course/410-sftp-deployment/"},
    {"/course/411-how-to-improve/", "/course/413-how-to-improve/"}
  ]
  @hello_git "/course/202-hello-git/"
  @branching_in_2025 "/course/202-git-branching/slides/"
  @git_slides "/course/201-git/slides/"
  @collaborating_subject "/course/203-git-collaborating/"
  @tls_subject "/course/513-tls/"
  @process_management_slides "/course/505-linux-process-management/slides/"
  @git_hooks_slides "/course/601-git-hooks/slides/"
  @container_isolation "/course/704-container-isolation/"

  describe "mapping/0" do
    test "answers for every page every edition published, with the page that succeeded it" do
      assert Archives.mapping() ==
               Map.new(
                 for {edition, pages} <- published_pages(), {path, page} <- pages do
                   {PageRef.edition_path(edition, path), page}
                 end
               )
    end
  end

  describe "editions/0" do
    test "names every page a host must hold, for every edition" do
      assert Archives.editions() ==
               Map.new(published_pages(), fn {edition, pages} ->
                 {edition,
                  Enum.map(pages, fn {path, _page} ->
                    PageRef.edition_path(edition, path)
                  end)}
               end)
    end
  end

  describe "resolve/1" do
    test "sends an archived chapter to what the course now holds at its name" do
      assert Archives.resolve("/2025/course/402-run-virtual-server/") ==
               {:ok, {:document, DocumentRef.new(404, "run-virtual-server", :exercise)}}
    end

    test "sends an archived deck to the deck of its chapter" do
      assert Archives.resolve("/2025/course/101-command-line/slides/") ==
               {:ok, {:document, DocumentRef.new(101, "command-line", :slides)}}
    end

    test "sends an archived cheatsheet to the cheatsheet of the same name" do
      assert Archives.resolve("/2025/cheatsheets/sysadmin/") == {:ok, {:cheatsheet, "sysadmin"}}
    end

    test "sends an archived chapter that is now a cheatsheet where the course says it went" do
      assert Archives.resolve("/2025/course/102-shell-scripting/") ==
               {:ok, {:cheatsheet, "shell-scripting"}}
    end

    test "sends an archived chapter that was renumbered to the chapter of the same name" do
      assert Archives.resolve("/2025/course/104-ssh/") ==
               {:ok, {:document, DocumentRef.new(103, "ssh", :subject)}}
    end

    test "sends the archived home page to the home page" do
      assert Archives.resolve("/2025/") == {:ok, :home}
    end

    test "answers for no page of an edition that was never archived" do
      assert Archives.resolve("/1999/course/402-run-virtual-server/") == :error
    end

    test "answers for no page the archived edition never published" do
      assert Archives.resolve("/2025/course/999-nowhere/") == :error
    end

    test "answers for no page when asked for nothing" do
      assert Archives.resolve(nil) == :error
    end
  end

  describe "__mix_recompile__?/0" do
    test "is answered no by the archives directory the module was compiled from" do
      refute Archives.__mix_recompile__?()
    end
  end

  # What each edition's manifest lists, in its own order, paired with the page
  # of the course that answers for it.
  defp published_pages do
    [
      {@current_edition, Enum.map(current_pages(), &{PageRef.output_path(&1), &1})},
      {"2025", published_in_2025()}
    ]
  end

  # The Advanced Deployment section is listed in the order of the numbers 2025
  # gave its pages, which the reverse proxy deployments no longer follow now that
  # they have traded them, and so are the last two sections, which have traded
  # theirs.
  defp published_in_2025 do
    basic_deployment =
      Enum.map(@basic_deployment_in_2025, fn {path, current_path} ->
        {path, current_page(current_path)}
      end)

    pages_of_2025()
    |> Enum.map(&path_in_2025/1)
    |> replace_section("/course/4", fn _pages -> basic_deployment end)
    |> replace_section("/course/5", &sort_by_path/1)
    |> replace_section(["/course/7", "/course/8"], &sort_by_path/1)
  end

  defp sort_by_path(pages), do: Enum.sort_by(pages, fn {path, _page} -> path end)

  defp replace_section(pages, prefix, replace) do
    in_section? = fn {path, _page} -> String.starts_with?(path, prefix) end
    {before, rest} = Enum.split_while(pages, &(not in_section?.(&1)))
    {section, after_section} = Enum.split_while(rest, in_section?)
    before ++ replace.(section) ++ after_section
  end

  # A manifest lists the home page, then the chapters, then the cheatsheets.
  # 2025 published "Shell Scripting" as a chapter, so its manifest lists it
  # among them, right after the command line pages, rather than among the
  # cheatsheets where the course holds it now. "Collaborating with Git" and "TLS"
  # were only decks in 2025, so their subjects are not among them, and "Process
  # Management on Linux" and "Git Hooks" had no deck, so neither are those, nor is
  # "Explore container isolation", which did not exist.
  defp pages_of_2025 do
    {command_line, rest} =
      current_pages()
      |> Enum.reject(
        &(&1 == @shell_scripting or
            PageRef.output_path(&1) in [
              @collaborating_subject,
              @tls_subject,
              @process_management_slides,
              @git_hooks_slides,
              @container_isolation
            ])
      )
      |> Enum.split_while(&command_line_page?/1)

    command_line ++ [@shell_scripting] ++ rest
  end

  defp command_line_page?(:home), do: true
  defp command_line_page?({:document, %DocumentRef{slug: "command-line"}}), do: true
  defp command_line_page?(_page), do: false

  # "Hello Git" did not exist in 2025. Where it is now, 2025 published the "Git
  # Branching" deck, which became part of the deck of "Version Control with
  # Git", so that is the page its path answers with.
  defp path_in_2025(page) do
    case PageRef.output_path(page) do
      @hello_git -> {@branching_in_2025, git_slides()}
      path -> {Map.get(@path_in_2025, path, path), page}
    end
  end

  defp git_slides, do: current_page(@git_slides)

  defp current_page(path), do: Enum.find(current_pages(), &(PageRef.output_path(&1) == path))

  defp current_pages do
    structure = Material.structure()

    [:home] ++
      Enum.flat_map(Structure.chapters(structure), &chapter_pages/1) ++
      Enum.map(structure.cheatsheets, &Cheatsheet.page_ref/1)
  end

  defp chapter_pages(%Chapter{} = chapter) do
    slides = if Chapter.slides?(chapter), do: [{:document, chapter.slides}], else: []
    [Chapter.page_ref(chapter) | slides]
  end
end
