/**
 * DokuWiki for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/dokuwiki/ (with the PHP script the builder runs in the
 * web container through the wiki's own functions, and the first feature of a wiki), and its AI items (ai/ in this
 * package) in the folder of their kind.
 *
 * What register() adds: what the assistant is told about DokuWiki wikis.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/** The plugin's name: a wiki is a php project in containers that the plugin claims, and the core's tools call its functions under it. */
export const PLATFORM = 'dokuwiki';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-dokuwiki-project.sh', 'cmd-tools-dokuwiki-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['dokuwiki-site-builder', 'dokuwiki-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['dokuwiki-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['dokuwiki-test'];

/** The prompt the installer places in the AI Prompts folder: a whole launch command for a new session. */
export const PROMPTS = ['dokuwiki-build-and-test'];

/** What the assistant is told about DokuWiki s/** What the assistant is told about DokuWiki wikis in this workspace. */
export function assistantContext(): string {
  return [
    'DokuWiki (a plugin, @webship.co/workspace-dokuwiki), the open-source wiki that keeps its pages in files: a wiki is built with',
    '`bash cmd-dokuwiki-project.sh <name> --install --add-users --sample-content` from a sites folder (dev, test, sandboxes, demos):',
    'DokuWiki 2026-07-14c "Mort", the release the plugin pins (its archive\'s digest checked), on the Workspace\'s php stack (Apache, PHP 8.4) with no database,',
    'on DDEV at https://<name>.ddev.site (the web container capped at 1 GB), or with `--runtime docker` or `podman` at the address the runtime gives it.',
    '`--install` sets the wiki up as its installer would (title, access rules on, no update check) with the workspace account its superuser; without it the wiki is left at its own installer (install.php).',
    '`--add-users` adds the default accounts: administrator (the admin group), editor (the user group: edits and uploads) and reader (the readers group: reads only);',
    '`--sample-content` adds the pages start, projects:start, projects:alpha (three revisions), projects:beta and private:plans (for the user group only), the media file projects:diagram.png, and builds the search index.',
    '`bash cmd-tools-dokuwiki-cli.sh <name>` says what the wiki is and its counts;',
    '`--sample-content` adds the sample content later, `--index` builds the search index, `--tidy` removes what a stopped test run left (edit locks, drafts, the sandbox namespace), `--add-users` gives the default accounts back their passwords and groups, `--cancel-users` deletes them (the wiki cannot suspend an account), `--run "<bin script>"` runs a script of the wiki\'s bin/ folder in the web container.',
    'A test suite writes its pages in the sandbox namespace and puts back what it changes.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the DokuWiki step pack; `--run` runs the suite.',
    `For DokuWiki wikis hand over to the agent \`${AGENTS[0]}\`, for testing one to \`${AGENTS[1]}\`.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <wiki>\``).join(', ')} in ai-commands/ and the prompt ${PROMPTS.map((a) => `\`${a}\``).join(', ')} in ai-prompts/.`,
    'Never run PHP on the host for a project; removing the project removes its files, the wiki\'s pages with them.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  if (typeof api.addAssistantContext === 'function') api.addAssistantContext(assistantContext);
}
