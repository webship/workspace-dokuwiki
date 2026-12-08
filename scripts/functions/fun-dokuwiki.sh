#!/usr/bin/env bash

# DokuWiki for the Webship Workspace: build a wiki of DokuWiki (the open-source wiki that keeps its pages in files) on
# the Workspace's php stack, with no database, from the release archive this plugin pins (checked against the
# release's digest); set it up as its installer would (its settings, its access rules, the workspace account as its
# superuser), make its default accounts and its sample content (pages with several revisions, a media file, a private
# namespace), and wire its step pack into the testing setup.
#
# Placed by `plugins.sh --install dokuwiki` in core/scripts/plugins/dokuwiki/functions/, where bootstrap sources it
# after the core's own functions. Everything runs in containers, never on the host:
#   - DDEV (the default): a php project (Apache, PHP 8.4, no database) with DokuWiki in web/, at
#     https://<name>.ddev.site, its web container capped at 1 GB.
#   - Docker Compose and Podman (--runtime docker|podman), through the core's runtime layer: the same php stack with no
#     database, at the address the runtime gives it (http://127.0.0.1:<port>).
# Lando, Docksal and Kubernetes are not proven yet: asked for one, the builder says so and changes nothing.
# Apache, not nginx: the release protects its data/ and conf/ folders with .htaccess files, which nginx ignores.
# The wiki's files are written by dokuwiki-site.php in the web container, through the wiki's own functions; what it
# reads (accounts, passwords) comes on its input, never on a command line.
#
# The container tool has no project type for DokuWiki, so a wiki of this plugin is recognised by a file on DDEV
# (.ddev/config.dokuwiki.yaml, written by the builder), and by the plugin's claim elsewhere.
# Four names are the ones the core's tools look for:
#   set_dokuwiki_users          the default accounts                   (cmd-tools-add-users.sh <project> dokuwiki)
#   add_dokuwiki_users          make them, with their groups            (the same tool, and --add-users of the builder)
#   cancel_dokuwiki_users       keep them from logging in (deleted)     (cmd-tools-cancel-users.sh <project> dokuwiki)
#   testing_configure_dokuwiki  the step pack in the testing stack      (cmd-tools-testing.sh <project>)

# The step pack a wiki is tested with, and the release line it is required at.
readonly DOKUWIKI_STEPS_PACKAGE='@webship-js/dokuwiki-steps';
readonly DOKUWIKI_STEPS_VERSION='^2.0.0';

# The release this plugin pins, and the digest of its archive (the one GitHub gives for the release's asset).
readonly DOKUWIKI_RELEASE='2026-07-14c';
readonly DOKUWIKI_SHA256='7e9b4dcb5ecb91a57f71b9b77dcec7bcf929959881464796611349ed1d183176';
readonly DOKUWIKI_DOWNLOAD="https://github.com/dokuwiki/dokuwiki/releases/download/release-${DOKUWIKI_RELEASE}/dokuwiki-${DOKUWIKI_RELEASE}.tgz";

# The folder of a wiki with the plugin's script, and the folder DokuWiki is in (the wiki's document root).
readonly DOKUWIKI_FILES='dokuwiki';
readonly DOKUWIKI_DOCROOT='web';

# The free memory a build asks for, in MB: Apache and PHP only (the wiki has no database).
readonly DOKUWIKI_MEMORY_MB=512;

# The project's PHP: DokuWiki 2026-07-14 asks for PHP 8.2 or later.
readonly DOKUWIKI_PHP='8.4';

# The default accounts, the ones a scenario logs in as: administrator (the admin group: the superuser), editor (the
# user group: edits and uploads) and reader (the readers group: reads the public pages only). Accounts are
# configuration, made once on the wiki; a test suite never creates or deletes one. The workspace account, the
# superuser --install makes, is not in this list.
function set_dokuwiki_users() {
  users=(administrator editor reader);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_fullname='Administrator' ;
  user_editor_fullname='Editor' ;
  user_reader_fullname='Reader' ;
  user_administrator_groups='admin,user' ;
  user_editor_groups='user' ;
  user_reader_groups='readers' ;
}

# The runtime of the project in this folder, or of a new build (--runtime, else the workspace's setting, else DDEV).
# A core without the runtime layer has DDEV only.
function dokuwiki_runtime() {
  if declare -f runtime_of > /dev/null ; then runtime_of "$@" ; else echo 'ddev' ; fi
}

# The address of the wiki in this folder (or of a new build named PROJECT_NAME, on DDEV); on another runtime the one
# the runtime gives it.
function dokuwiki_url() {
  if [ "$(dokuwiki_runtime)" != 'ddev' ] && declare -f rt_url > /dev/null ; then rt_url ; return ; fi
  echo "https://${1:-${PROJECT_NAME}}.ddev.site" ;
}

# Is this folder a DokuWiki wiki of this plugin? On DDEV the builder leaves .ddev/config.dokuwiki.yaml in it; on
# another runtime the project carries the plugin's claim.
function dokuwiki_is_project() {
  local project_path="$1" ;
  [ -f "${project_path}/.ddev/config.dokuwiki.yaml" ] && return 0 ;
  if declare -f rt_is_platform > /dev/null ; then rt_is_platform "${project_path}" dokuwiki ; return $? ; fi
  return 1 ;
}

# Go to the project a tool was asked about, or say why not.
function dokuwiki_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! dokuwiki_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a DokuWiki wiki of this plugin." ;
    return 1 ;
  fi
  dokuwiki_refresh_files "${project_path}" || return 1 ;
  cd "${project_path}" || return 1 ;
}

# The wiki's copy of the plugin's script (dokuwiki/), brought up to the installed plugin's, so a plugin updated with
# --install reaches the wikis built before it. The wiki's own values (dokuwiki/env) stay.
function dokuwiki_refresh_files() {
  local project_path="$1" from="${WORKSPACE_SCRIPTS}/plugins/dokuwiki" ;
  [ -d "${project_path}/${DOKUWIKI_FILES}" ] || return 0 ;
  if [ -f "${from}/dokuwiki-site.php" ] && ! cmp -s "${from}/dokuwiki-site.php" "${project_path}/${DOKUWIKI_FILES}/dokuwiki-site.php" ; then
    cp "${from}/dokuwiki-site.php" "${project_path}/${DOKUWIKI_FILES}/dokuwiki-site.php" || return 1 ;
  fi
}

# A value of the wiki's own values (dokuwiki/env), never printed by the tools: DOKUWIKI_RELEASE, DOKUWIKI_URL.
function dokuwiki_setting() {
  sed -n "s/^$1=\\(.*\\)\$/\\1/p" "${2:-.}/${DOKUWIKI_FILES}/env" 2>/dev/null | head -n 1 ;
}

# The free memory of this machine, in MB (what the kernel says is available).
function dokuwiki_free_memory() {
  awk '/^MemAvailable:/ { print int($2 / 1024) }' /proc/meminfo 2>/dev/null ;
}

# The release archive (with retries), checked against its digest, unpacked into web/: nothing else is put in place.
function dokuwiki_fetch() {
  # Two declarations: the words of one are all expanded before any is assigned.
  local project_path="$1" i ;
  local archive="${project_path}/${DOKUWIKI_FILES}/release.tgz" ;
  echo "Fetching DokuWiki ${DOKUWIKI_RELEASE} from ${DOKUWIKI_DOWNLOAD}." ;
  for i in 1 2 3 4 5 ; do
    curl -fsSL --retry 3 --connect-timeout 30 -o "${archive}" "${DOKUWIKI_DOWNLOAD}" < /dev/null && break ;
    [ "${i}" = 5 ] && { echo "DokuWiki could not be fetched from ${DOKUWIKI_DOWNLOAD}." ; return 1 ; } ;
    sleep 5 ;
  done
  if ! echo "${DOKUWIKI_SHA256}  ${archive}" | sha256sum -c --quiet - > /dev/null 2>&1 ; then
    rm -f "${archive}" ;
    echo "The archive of DokuWiki ${DOKUWIKI_RELEASE} is not the one this plugin pins (sha256 ${DOKUWIKI_SHA256:0:12}…): nothing is put in place." ;
    return 1 ;
  fi
  local unpack ; unpack="$(mktemp -d -p "${project_path}")" || return 1 ;
  tar -xzf "${archive}" -C "${unpack}" || { rm -rf "${unpack}" ; echo "The archive of DokuWiki could not be unpacked." ; return 1 ; } ;
  rm -rf "${project_path:?}/${DOKUWIKI_DOCROOT}" && mv "${unpack}/dokuwiki-${DOKUWIKI_RELEASE}" "${project_path}/${DOKUWIKI_DOCROOT}" || return 1 ;
  rm -rf "${unpack}" "${archive}" ;
}

# Write the project's files: the plugin's script, and on DDEV the claim (.ddev/config.dokuwiki.yaml) and the cap of
# the web container's memory; on another runtime the plugin's claim.
function dokuwiki_write_config() {
  local project_path="$1" runtime="${2:-ddev}" ;
  local from="${WORKSPACE_SCRIPTS}/plugins/dokuwiki" ;
  if [ ! -f "${from}/dokuwiki-site.php" ] ; then
    echo "dokuwiki-site.php is not in ${from}: install the plugin (plugins.sh --install dokuwiki)." ;
    return 1 ;
  fi
  mkdir -p "${project_path}/${DOKUWIKI_FILES}" || return 1 ;
  cp "${from}/dokuwiki-site.php" "${project_path}/${DOKUWIKI_FILES}/" || return 1 ;
  if [ "${runtime}" != 'ddev' ] ; then
    ( cd "${project_path}" && rt_claim dokuwiki ) || return 1 ;
    return 0 ;
  fi
  cat > "${project_path}/.ddev/config.dokuwiki.yaml" <<YAMLEOF
# DokuWiki in this project: the release ${DOKUWIKI_RELEASE} in ../${DOKUWIKI_DOCROOT}, the wiki's own values in
# ../${DOKUWIKI_FILES}/env. Written by the DokuWiki builder of the workspace; build again rather than editing.
web_environment:
  - DOKUWIKI_RELEASE=${DOKUWIKI_RELEASE}
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.dokuwiki-memory.yaml" <<YAMLEOF
# The web container of this DokuWiki never takes more than 1 GB. Written by the DokuWiki builder of the workspace.
services:
  web:
    mem_limit: 1g
YAMLEOF
}

# The wiki's own values (dokuwiki/env, which only you can read): its release and its address.
function dokuwiki_write_env() {
  local project_path="$1" base_url="$2" ;
  ( umask 077 && cat > "${project_path}/${DOKUWIKI_FILES}/env" <<ENVEOF
# The values of this DokuWiki, made by the DokuWiki builder of the workspace; never printed.
DOKUWIKI_RELEASE=${DOKUWIKI_RELEASE}
DOKUWIKI_URL=${base_url}
ENVEOF
  ) ;
}

# Run a command line in the web container, in DokuWiki's folder; what is piped in reaches it.
function dokuwiki_exec() {
  ddev exec "cd /var/www/html/${DOKUWIKI_DOCROOT} && $1" ;
}

# The answer of the wiki's front page, asked in the web container: 200 once it is up (and 200 at its installer before
# it is set up).
function dokuwiki_probe() {
  ddev exec "curl -s -o /dev/null -m 15 -w '%{http_code}' http://127.0.0.1/doku.php" < /dev/null 2>/dev/null | tr -d '\r' | tail -1 ;
}

# Wait until the wiki answers, in the project's folder: up to five minutes.
function dokuwiki_wait() {
  local attempt code="" ;
  for attempt in $(seq 1 100) ; do
    code="$(dokuwiki_probe)" ;
    [ "${code}" = '200' ] && return 0 ;
    sleep 3 ;
  done
  echo "DokuWiki did not answer (its front page: ${code:-none}); the end of the web server's log:" ;
  ddev logs --tail 40 < /dev/null 2>/dev/null ;
  return 1 ;
}

# Run a command of dokuwiki-site.php in the web container, on the wiki's folder. Its input (accounts and their
# passwords) travels on its standard input, never on a command line.
function dokuwiki_site() {
  ddev exec "php /var/www/html/${DOKUWIKI_FILES}/dokuwiki-site.php /var/www/html/${DOKUWIKI_DOCROOT} $1" ;
}

# Accounts as the input of dokuwiki-site.php: JSON on stdout. Rows (login, full name, e-mail, password, groups) travel
# in DOKUWIKI_ROWS, never on a command line; the title of the wiki in DOKUWIKI_TITLE.
function dokuwiki_json_accounts() {
  python3 -c '
import json, os
rows = [r.split("\x1f") for r in os.environ.get("DOKUWIKI_ROWS", "").split("\x1e") if r]
print(json.dumps({"title": os.environ.get("DOKUWIKI_TITLE", "Webship test wiki"),
                  "accounts": [{"login": l, "name": n, "email": m, "password": p, "groups": g} for l, n, m, p, g in rows]}))' ;
}

# The default accounts (set_dokuwiki_users) as rows of dokuwiki_json_accounts.
function dokuwiki_rows() {
  local user user_name user_full user_mail user_password user_groups rows="" ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_full="user_${user}_fullname"; user_mail="user_${user}_mail";
    user_password="user_${user}_password"; user_groups="user_${user}_groups";
    rows="${rows}${!user_name}"$'\x1f'"${!user_full:-${!user_name}}"$'\x1f'"${!user_mail}"$'\x1f'"${!user_password}"$'\x1f'"${!user_groups:-user}"$'\x1e' ;
  done
  printf '%s' "${rows}" ;
}

# The release the wiki runs, as DokuWiki says it (its VERSION file).
function dokuwiki_version() {
  dokuwiki_exec "cat VERSION" < /dev/null 2>/dev/null | tr -d '\r' | tail -n 1 ;
}

# Set the wiki up as its installer would (dokuwiki-site.php configure): the title "Webship test wiki", access rules on
# (everybody reads, the "user" group edits and uploads), the update check off, the workspace account its superuser (the
# admin group), install.php removed.
function dokuwiki_install() {
  DOKUWIKI_ROWS="${account_name}"$'\x1f'"${account_name}"$'\x1f'"${account_mail:-${account_name}@example.com}"$'\x1f'"${account_pass}"$'\x1f'"admin,user"$'\x1e' \
    dokuwiki_json_accounts | dokuwiki_site configure || { echo "DokuWiki could not be set up." ; return 1 ; } ;
}

# The wiki's search index (bin/indexer.php): the pages a build wrote are found by the search.
function dokuwiki_index() {
  dokuwiki_exec "php bin/indexer.php -q" < /dev/null > /dev/null 2>&1 || echo "The search index was not built: the search finds the pages once it is (cmd-tools-dokuwiki-cli.sh <wiki> --index)." ;
}

# The sample content: the pages (start, projects:start, projects:alpha with three revisions, projects:beta,
# private:plans), the media file projects:diagram.png, the access rules of the private namespace; then the index.
function dokuwiki_sample() {
  dokuwiki_site content < /dev/null || return 1 ;
  dokuwiki_index ;
}

# Build a DokuWiki from nothing: the project and the release archive (its digest checked); with --install the wiki set
# up, the workspace account its superuser; with --add-users the default accounts; with --sample-content the pages,
# their revisions and a media file. Without --install the wiki is left at its own installer (install.php), for a person
# to fill in.
function dokuwiki_build() {
  trim_project_name ;
  local release="${DOKUWIKI_VERSION:-${site_dokuwiki_release:-${DOKUWIKI_RELEASE}}}" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  local runtime ; runtime="$(cd "${WORKSPACE_ROOT}/${doc_name}" && dokuwiki_runtime)" ;

  case "${runtime}" in
    ddev|docker|podman) ;;
    *) echo "DokuWiki builds on DDEV, Docker Compose and Podman for now (--runtime ddev, docker or podman), not on ${runtime}: that runtime is not proven for it yet. Nothing was changed." ; exit 1 ;;
  esac
  if [ "${runtime}" != 'ddev' ] && ! declare -f rt_claim > /dev/null ; then
    echo "--runtime ${runtime} needs a Webship Workspace whose runtimes know a platform's projects (rt_claim): update the workspace, or build on DDEV. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${release}" != "${DOKUWIKI_RELEASE}" ] ; then
    echo "This plugin builds DokuWiki ${DOKUWIKI_RELEASE}, the release it pins (its archive's digest checked), not ${release}. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the default accounts go into the wiki --install sets up." ;
    exit 1 ;
  fi
  if [ "${SAMPLE_CONTENT}" == 'yes' ] && { [ "${INSTALL}" != 'yes' ] || [ "${ADD_USERS}" != 'yes' ] ; } ; then
    echo "--sample-content needs --install and --add-users: its pages are saved as the default accounts administrator and editor." ;
    exit 1 ;
  fi
  if [ "${INSTALL}" == 'yes' ] && [[ "${account_name}" =~ ^(administrator|editor|reader)$ ]] ; then
    echo "The workspace account is named ${account_name}, as one of the default accounts (administrator, editor, reader): give the workspace account another name. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${INSTALL}" == 'yes' ] && ! [[ "$(printf '%s' "${account_name}" | tr 'A-Z' 'a-z')" =~ ^[a-z0-9._-]+$ ]] ; then
    echo "The workspace account ${account_name} must be letters, digits, dots, dashes or underscores to be a login of the wiki. Nothing was changed." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its containers take it). Nothing was changed." ;
    exit 1 ;
  fi
  local free ; free="$(dokuwiki_free_memory)" ;
  if [ -n "${free}" ] && [ "${free}" -lt "${DOKUWIKI_MEMORY_MB}" ] ; then
    echo "DokuWiki needs about ${DOKUWIKI_MEMORY_MB} MB of free memory (Apache and PHP); this machine has ${free} MB available now. Stop a site you do not need, then build again. Nothing was changed." ;
    exit 1 ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers.
  drop_database ;
  rm -rf "${PROJECT_NAME:?}" ;
  mkdir -p "${PROJECT_NAME}/${DOKUWIKI_FILES}" ;
  cd "${project_path}" || exit 1 ;

  dokuwiki_fetch "${project_path}" || exit 1 ;
  if [ "${runtime}" = 'ddev' ] ; then
    ddev config --project-type=php --docroot=${DOKUWIKI_DOCROOT} --php-version=${DOKUWIKI_PHP} --webserver-type=apache-fpm \
      --project-name=${PROJECT_NAME} --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  else
    # The runtime's own project: Docker Compose or Podman, through the runtime layer: its php stack, no database.
    ddev config --project-type=php --docroot=${DOKUWIKI_DOCROOT} --php-version=${DOKUWIKI_PHP} --project-name=${PROJECT_NAME} \
      --omit-containers=db --auto < /dev/null || exit 1 ;
  fi
  dokuwiki_write_config "${project_path}" "${runtime}" || exit 1 ;
  # The address once the runtime has given the project its port.
  local base_url ; base_url="$(dokuwiki_url)" ;
  dokuwiki_write_env "${project_path}" "${base_url}" || exit 1 ;

  echo "Starting the project: PHP ${DOKUWIKI_PHP}, no database." ;
  ddev_up start -y < /dev/null || exit 1 ;
  dokuwiki_wait || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    echo "Setting the wiki up: the workspace account (${account_name}) as its superuser." ;
    dokuwiki_install || exit 1 ;
    if [ "${ADD_USERS}" == 'yes' ] ; then
      set_dokuwiki_users ;
      add_dokuwiki_users || exit 1 ;
      cd "${project_path}" || exit 1 ;
      users=() ;
    fi
    if [ "${SAMPLE_CONTENT}" == 'yes' ] ; then
      echo "Adding the sample content: the pages and their revisions, the media file, the private namespace, the search index." ;
      dokuwiki_sample || exit 1 ;
    fi
    echo "${doc_name} ${PROJECT_NAME} has been installed: DokuWiki $(dokuwiki_version)." ;
    echo "The wiki: ${base_url}" ;
    echo "The workspace account logs in as ${account_name}, the wiki's superuser." ;
  else
    echo "${doc_name} ${PROJECT_NAME} is ready at ${base_url%/}/install.php: DokuWiki's own installer, for a person to fill in." ;
    echo "Build it again with --install (and --add-users, --sample-content) for the workspace account as its superuser and the default accounts." ;
  fi

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Make the default accounts, or give them back their passwords and groups. The list is loaded by the caller
# (set_dokuwiki_users): the core's add_users, the builder, the tool.
function add_dokuwiki_users() {
  dokuwiki_enter_project || return 1 ;
  local user user_name user_mail user_password user_groups ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_password="user_${user}_password"; user_groups="user_${user}_groups";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo "  User password: ${!user_password}";
    echo "    User groups: ${!user_groups:-user}";
    echo " ================================================================= ";
  done
  DOKUWIKI_ROWS="$(dokuwiki_rows)" dokuwiki_json_accounts | dokuwiki_site accounts > /dev/null ;
  local status=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# Keep the default accounts from logging in: the wiki cannot suspend an account, so they are deleted (the pages they
# wrote stay); --add-users makes them again. Never the workspace account.
function cancel_dokuwiki_users() {
  dokuwiki_enter_project || return 1 ;
  local user user_name user_mail names=() ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo " ================================================================= ";
    names+=("${!user_name}") ;
  done
  python3 -c 'import json, sys; print(json.dumps({"logins": sys.argv[1:]}))' "${names[@]}" | dokuwiki_site cancel ;
  local status=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# What cmd-tools-dokuwiki-cli.sh does: the first of --add-users, --cancel-users, --sample-content, --index, --tidy,
# --run that was asked for; with none of them, what the wiki is and its counts.
function dokuwiki_cli_tool() {
  trim_project_name ;
  dokuwiki_enter_project || exit 1 ;

  [ "$(dokuwiki_probe)" = '200' ] || ddev start -y < /dev/null > /dev/null || exit 1 ;
  dokuwiki_wait > /dev/null || { echo "DokuWiki of ${PROJECT_NAME} does not answer; start it again (ddev restart in ${doc_name}/${PROJECT_NAME})." ; exit 1 ; } ;

  set_dokuwiki_users ;
  if [ "${ADD_USERS}" == 'yes' ] ; then
    add_dokuwiki_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    cancel_dokuwiki_users ;
  elif [ "${SAMPLE_CONTENT}" == 'yes' ] ; then
    dokuwiki_sample ;
  elif [ "${INDEX}" == 'yes' ] ; then
    dokuwiki_index && echo "The search index is built." ;
  elif [ "${TIDY}" == 'yes' ] ; then
    # What a test run left: edit locks, drafts, and the pages and files of the sandbox namespace.
    dokuwiki_site tidy < /dev/null ;
  elif [ "${RUN}" != '_none_' ] ; then
    # A command of the wiki's own bin/ folder, in the web container (indexer.php, wantedpages.php, plugin.php …).
    if ! [[ "${RUN}" =~ ^[a-z][a-z0-9_-]*\.php([[:space:]]+--?[A-Za-z0-9=._/:@-]+|[[:space:]]+[A-Za-z0-9._:/-]+)*$ ]] ; then
      echo "--run takes a script of the wiki's bin/ folder and its options, like \"indexer.php -q\" or \"wantedpages.php\"." ;
      exit 1 ;
    fi
    dokuwiki_exec "php bin/${RUN}" < /dev/null ;
  else
    echo "${doc_name}/${PROJECT_NAME}: DokuWiki $(dokuwiki_version)" ;
    echo "  the wiki:  $(dokuwiki_setting DOKUWIKI_URL)" ;
    echo "  its counts: $(dokuwiki_site counts < /dev/null 2>/dev/null | tr -d '\r' | tail -n 1)" ;
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a DokuWiki. The core's testing_configure calls this in the project folder once
# webship-js is scaffolded and before the dependencies are installed; for a project that is not one of this plugin's it
# changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives cucumber.js
# the tags that keep the pack's assertions that must fail out of a normal run, the account that puts back what a
# scenario changed (manager: administrator), the folder of the files a scenario uploads (the pack's fixtures), the
# console line of the administration's own security check to ignore, and the users registry of the default accounts (a
# handle a scenario reads, mapped to an account; never the workspace account), and writes a first feature when the
# project has none of its own. Every part is skipped when it is already there, so a second run adds what the first
# missed and never resets a suite.
function testing_configure_dokuwiki() {
  local project_path="$1";
  dokuwiki_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  DokuWiki: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the DokuWiki step pack (${DOKUWIKI_STEPS_PACKAGE} ${DOKUWIKI_STEPS_VERSION}).";
  set_dokuwiki_users ;
  local registry="" user user_name user_password ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_name}|${!user_password}"$'\n' ;
  done

  local address ;
  address="$(cd "${project_path}" && dokuwiki_setting DOKUWIKI_URL)" ;
  [ -n "${address}" ] || address="$(cd "${project_path}" && dokuwiki_url "$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' .ddev/config.yaml 2>/dev/null | head -n 1)")" ;

  python3 - "${project_path}" "${DOKUWIKI_STEPS_PACKAGE}" "${DOKUWIKI_STEPS_VERSION}" 'WIKI' "${registry}" "${address}" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry, address = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

# The administration's own security check loads a file of the data folder expecting a 403, and the browser logs that
# refusal: it is the wiki working as it should, so the console check of webship-js leaves that line alone. A
# javascript block of the project's own gets the key; without one, a block with that key alone (webship-js keeps its
# defaults for the others).
ignore_js = False
if 'dont-panic-if-you-see-this' not in src:
    js = re.search(r"^([ \t]*)javascript:[ \t]*\{", src, re.M)
    if js and 'ignore:' not in src[js.end():src.find('}', js.end())]:
        src = src[:js.end()] + " ignore: 'dont-panic-if-you-see-this-in-your-logs'," + src[js.end():]
        print("  cucumber.js: the console line of the administration's own security check is ignored")
    elif not js:
        ignore_js = True

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*manager:", src, re.M):
    additions += [
        pad + "// The account that puts back what a scenario changed (pages, uploaded files): one that may edit and delete everywhere.",
        pad + "manager: process.env.MANAGER || 'administrator',",
    ]
if not re.search(r"^[ \t]*fixtures:", src, re.M):
    additions += [
        pad + "// The folder of the files a scenario uploads: the pack's own (upload-test.png, not-allowed.exe).",
        pad + "fixtures: process.env.WIKI_FIXTURES || 'node_modules/%s/tests/fixtures'," % pack,
    ]
if ignore_js:
    additions += [
        pad + "// The administration's own security check loads a file of the data folder expecting a 403: the browser logs it.",
        pad + "javascript: { ignore: 'dont-panic-if-you-see-this-in-your-logs' },",
    ]
    print("  cucumber.js: the console line of the administration's own security check is ignored")
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of the wiki (the default accounts:",
        pad + "// cmd-tools-dokuwiki-cli.sh --add-users). Override one with %s_<HANDLE>_USER and %s_<HANDLE>_PASSWORD." % (prefix, prefix),
        pad + "users: {",
    ]
    for handle, login, password in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { username: process.env.%s_USER || '%s', password: process.env.%s_PASSWORD || '%s' }," % (handle, env, login, env, password))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]
    print('  cucumber.js: the managing account and the folder of the files to upload')

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the wiki's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the wiki (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the wiki yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/dokuwiki/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the pages and the history of the wiki" ;
  fi

  # The scenarios log in as the default accounts: make sure the wiki has them, once it answers again (installing the
  # testing stack may restart the project).
  if ! ( cd "${project_path}" && dokuwiki_wait > /dev/null 2>&1 ) ; then
    echo "  DokuWiki does not answer: is the wiki running (ddev start in ${project_path})? The default accounts were not checked." ;
  elif ! ( cd "${project_path}" && add_dokuwiki_users > /dev/null 2>&1 ) ; then
    echo "  The default accounts could not be written (bash cmd-tools-dokuwiki-cli.sh <wiki> --add-users says why)." ;
  else
    echo "  the default accounts are on the wiki (${users[*]})" ;
  fi
}
