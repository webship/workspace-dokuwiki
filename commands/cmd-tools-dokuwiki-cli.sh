#!/usr/bin/env bash

# Installed by the DokuWiki plugin (plugins.sh --install dokuwiki); __WORKSPACE__ is the workspace it was installed into.
#
# A DokuWiki of this folder: what it is and its counts; --add-users and --cancel-users the default accounts;
# --sample-content the pages, their revisions and a media file; --index the search index; --tidy what a stopped test
# run left; --run a script of the wiki's bin/ folder.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

ARGPARSE_DESCRIPTION="A DokuWiki of __WORKSPACE__: what it is, its accounts, its sample content, its search index"
# The args file comes with the plugin: core/scripts/plugins/dokuwiki/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/dokuwiki/args/arg-dokuwiki-cli.sh || exit 1 ;

shift $#;

dokuwiki_cli_tool ;
