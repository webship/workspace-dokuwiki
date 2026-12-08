#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its project in containers and its host name.')
parser.add_argument('--runtime',
                    dest='RUNTIME',
                    default="_none_",
                    choices=['ddev', 'docker', 'podman'],
                    help='The container runtime to build on: ddev (the default), docker (Docker Compose) or podman. DokuWiki is not proven on Lando, Docksal or Kubernetes yet.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Set the wiki up as its installer would: the title "Webship test wiki", access rules on (everybody reads, logged-in users edit), no update check, the workspace account its superuser. Without it the wiki is left at its own installer (install.php).')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, add the default accounts the test scenarios log in as: administrator (the admin group), editor (the user group: edits and uploads) and reader (the readers group: reads only).')
parser.add_argument('-s', '--sample-content',
                    action='store_true',
                    default=False,
                    help='With --install and --add-users, add the sample content the step pack reads: the pages start, projects:start, projects:alpha (three revisions), projects:beta and private:plans (for the user group only), the media file projects:diagram.png, and the search index.')
parser.add_argument('-v', '--release',
                    dest='DOKUWIKI_VERSION',
                    default="",
                    help='The release of DokuWiki: only 2026-07-14c, the release this plugin pins (its archive\'s digest checked), is built. Example: --release 2026-07-14c')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the wiki in a browser when it is ready.')
ARGEOF
