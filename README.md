# @webship.co/workspace-dokuwiki

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-dokuwiki) · [GitHub](https://github.com/webship/workspace-dokuwiki) · [Issues](https://github.com/webship/workspace-dokuwiki/issues) · [Changelog](https://github.com/webship/workspace-dokuwiki/blob/1.0.x/CHANGELOG.md) · [Docs](https://webship.co/docs/webship-workspace/1.0.x/plugins/dokuwiki) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

DokuWiki, the open-source wiki that keeps its pages in files, for the
[Webship Workspace](https://github.com/webship/workspace), container-based (DDEV by default). The plugin brings:

- **a builder**, `cmd-dokuwiki-project.sh`: a real DokuWiki, 2026-07-14c "Mort" from the release archive the plugin
  pins (its digest checked), on the Workspace's php stack (Apache, PHP 8.4) with no database, set up as its installer
  would with the update check off, the workspace account as its superuser, the default accounts, and sample content:
  pages with several revisions, a media file, a private namespace, and the search index;
- **a tool**, `cmd-tools-dokuwiki-cli.sh`: what a wiki is and its counts, the default accounts, the sample content, the
  search index, a clean-up after a stopped test run, and a script of the wiki's `bin/` folder;
- **the step pack** [`@webship-js/dokuwiki-steps`](https://github.com/webship/dokuwiki-steps) wired into the
  workspace's testing setup, with a first feature for a wiki;
- **AI items** in their folders: two agents, a skill, a command and a prompt.

## Install

From the workspace's root, the same steps as Settings → Plugins:

```bash
bash core/scripts/plugins.sh --require @webship.co/workspace-dokuwiki
bash core/scripts/plugins.sh --activate dokuwiki --with-needs
bash core/scripts/plugins.sh --install dokuwiki --with-needs
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require dokuwiki --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The plugin has nothing to configure.

## What it needs

- A sites folder: one of the `dev`, `test`, `sandboxes` or `demos` plugins. The commands are placed there.
- The AI folders `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`, where its AI items land.
- A container runtime: DDEV (the default), Docker Compose or Podman (`--runtime`). Lando, Docksal and Kubernetes are
  not proven for it yet: asked for one, the builder says so and changes nothing.
- A download of the release archive from github.com with each build (about 4 MB), and memory: the builder asks for
  512 MB free before it starts (`free -m`); on DDEV the web container is capped at 1 GB.

## Build a wiki

```bash
cd ~/workspace/sandboxes                      # or dev, test, demos
bash cmd-dokuwiki-project.sh teamwiki --install --add-users --sample-content
```

The wiki answers at `https://teamwiki.ddev.site`.

| Flag | What it does |
| --- | --- |
| `--install` | The wiki set up as its installer would: the title "Webship test wiki", access rules on (everybody reads, the `user` group edits and uploads), the update check off, the workspace account its superuser (the `admin` group), `install.php` removed |
| `--add-users` | With `--install`: the default accounts |
| `--sample-content` | With `--install` and `--add-users`: the pages, their revisions, a media file, the private namespace and the search index |
| `--release 2026-07-14c` | Only the release the plugin pins is built |
| `--runtime <runtime>` | `ddev` (the default), `docker` (Docker Compose) or `podman` |
| `--launch` | Open the wiki when it is ready |

Without `--install` the wiki is left at its own installer (`install.php`), for a person to fill in. A project of the
same name is deleted first, with its files: the wiki's pages are files of the project.

Apache, not nginx: the release keeps its `data/` and `conf/` folders to itself with `.htaccess` files, which nginx
ignores. The builder's site script (`dokuwiki-site.php`, in the project's `dokuwiki/` folder) runs in the web container:
it writes the settings, the access rules and the accounts (bcrypt hashes) as the installer does, and saves the pages
with the wiki's own `saveWikiText()`, so each has its history. The passwords travel on the script's input, never on a
command line. The wiki's own values (`dokuwiki/env`) are readable by their owner only.

### On Docker Compose and Podman

`--runtime docker` or `--runtime podman` builds through the Workspace's runtime layer: the same php stack with no
database, at the address the runtime gives it (`http://127.0.0.1:<port>`). The project carries the plugin's claim, so
its row offers the runtime's menu and the Tests menu the test users.

### The default accounts

| Account | Groups | What it may do |
| --- | --- | --- |
| `administrator` | admin, user | The superuser: the administration, deleting files |
| `editor` | user | Edits and uploads everywhere, reads the private namespace |
| `reader` | readers | Reads the public pages only |

They log in with the workspace's shared test password. The Tests menu of a wiki's row offers them, the same as
`bash cmd-tools-add-users.sh teamwiki dokuwiki` and `bash cmd-tools-cancel-users.sh teamwiki dokuwiki`. The wiki cannot
suspend an account, so cancelling deletes them (the pages they wrote stay); adding makes them again.

### The sample content

The pages `start` (four headings, so a table of contents), `projects:start`, `projects:alpha` (three revisions: "First
draft" and "Added the schedule" by editor, "Moved the start and added the team" by administrator), `projects:beta`,
`private:plans` (for the `user` group only: the access rules `private:* @ALL None` and `private:* @user Upload`), the
media file `projects:diagram.png`, and the search index (`bin/indexer.php`).

## The tool

```bash
bash cmd-tools-dokuwiki-cli.sh teamwiki                          # what the wiki is: release, address, counts
bash cmd-tools-dokuwiki-cli.sh teamwiki --add-users              # the default accounts, their passwords and groups back
bash cmd-tools-dokuwiki-cli.sh teamwiki --cancel-users           # delete them
bash cmd-tools-dokuwiki-cli.sh teamwiki --sample-content         # the sample content, when it is not there
bash cmd-tools-dokuwiki-cli.sh teamwiki --index                  # the search index of the pages
bash cmd-tools-dokuwiki-cli.sh teamwiki --tidy                   # put back what a stopped test run left
bash cmd-tools-dokuwiki-cli.sh teamwiki --run "wantedpages.php"  # a script of the wiki's bin/ folder, in the web container
```

`--tidy` removes edit locks, drafts, and the pages and files of the `sandbox` namespace, where test suites write.

## Testing a wiki

```bash
bash cmd-tools-testing.sh teamwiki                       # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh teamwiki --run
```

The testing setup adds `@webship-js/dokuwiki-steps` to the project, its step definitions to `cucumber.js`, the managing
account (`manager`, `administrator`, which puts back what a scenario changed), the folder of the files a scenario
uploads (`fixtures`, the pack's own), the users registry (`administrator`, `editor`, `reader`), the console line of the
administration's own security check to ignore, and `tests/features/site.feature`.

## AI items

| Kind | Item | What it is for |
| --- | --- | --- |
| Agent | `dokuwiki-site-builder` | Build, look after and remove DokuWiki wikis |
| Agent | `dokuwiki-tester` | Test a wiki with the step pack: look at the screens first, write scenarios, run, read |
| Skill | `dokuwiki-scenarios` | The pack's phrases by area, the sample content, the traps found on real wikis, whole features |
| Command | `/dokuwiki-test <wiki>` | Set the testing stack up, run the suite, report |
| Prompt | `dokuwiki-build-and-test` | Build a wiki and prove it with its first feature |

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with a real role of DokuWiki (the build makes them with its own tools).

| User | Role in DokuWiki | What they can do |
| --- | --- | --- |
| `administrator` | groups admin,user | Superuser: admin, ACL, plugins |
| `editor` | group user | Edits and uploads |
| `reader` | group readers (custom, ACL read) | Reads public pages only |

Roles as DokuWiki documents them: https://www.dokuwiki.org/acl

## License

ISC (see `LICENSE`). DokuWiki itself is GPL-2.0: the plugin downloads DokuWiki's own release and carries none of it.

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.
