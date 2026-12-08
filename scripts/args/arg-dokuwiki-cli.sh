#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the DokuWiki project in this folder.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default accounts (administrator, editor and reader), or give them back their passwords and groups.')
parser.add_argument('-c', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Keep the default accounts from logging in: the wiki cannot suspend an account, so they are deleted (the pages they wrote stay); --add-users makes them again.')
parser.add_argument('-s', '--sample-content',
                    action='store_true',
                    default=False,
                    help='Add the sample content the step pack reads: the pages with their revisions, the media file projects:diagram.png, the private namespace, and the search index.')
parser.add_argument('-x', '--index',
                    action='store_true',
                    default=False,
                    help='Build the wiki\'s search index (bin/indexer.php): the pages written outside the browser are found by the search.')
parser.add_argument('-t', '--tidy',
                    action='store_true',
                    default=False,
                    help='Put back what a stopped test run left: edit locks, drafts, and the pages and files of the sandbox namespace.')
parser.add_argument('-r', '--run',
                    dest='RUN',
                    default="_none_",
                    help='Run a script of the wiki\'s bin/ folder in the web container. Example: --run "wantedpages.php"')
ARGEOF
