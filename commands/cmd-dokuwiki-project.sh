#!/usr/bin/env bash

# workspace-name: DokuWiki (wiki)

# Installed by the DokuWiki plugin (plugins.sh --install dokuwiki); __WORKSPACE__ is the workspace it was installed into.
#
# Build a DokuWiki in containers on the Workspace's php stack (Apache and PHP, no database), from the release archive
# this plugin pins (its digest checked): on DDEV at https://<name>.ddev.site. With --install the wiki is set up as its
# installer would, the workspace account its superuser; with --add-users the default accounts; with --sample-content
# pages with several revisions, a media file and a private namespace.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="dokuwiki";
distribution_title="DokuWiki";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} wiki in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/dokuwiki/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/dokuwiki/args/arg-dokuwiki.sh || exit 1 ;

shift $#;

dokuwiki_build ;
