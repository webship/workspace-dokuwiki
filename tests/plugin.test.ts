import test, { after } from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import path from 'path';
import os from 'os';
import { spawnSync } from 'child_process';

import { assistantContext, PLATFORM, COMMANDS, AGENTS, SKILLS, AI_COMMANDS, PROMPTS } from '../src/index';

// Compiled, this test runs from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const read = (f: string) => fs.readFileSync(path.join(PKG, f), 'utf8');
const pkg = JSON.parse(read('package.json'));
const manifest = pkg.workspacePlugin;
const FUN = read('scripts/functions/fun-dokuwiki.sh');
const SITE = read('scripts/dokuwiki-site.php');
const FUNCTIONS = path.join(PKG, 'scripts/functions/fun-dokuwiki.sh');
const made: string[] = [];

after(() => { for (const d of made) fs.rmSync(d, { recursive: true, force: true }); });

/** A function of the builder's functions file, as written. */
const fn = (name: string) => FUN.slice(FUN.indexOf(`function ${name}()`), FUN.indexOf('\n}\n', FUN.indexOf(`function ${name}()`)) + 2);
/** A folder of its own for a test, removed after. */
const folder = () => { const d = fs.mkdtempSync(path.join(os.tmpdir(), 'dokuwiki-')); made.push(d); return d; };
/** Run bash with the builder's functions sourced. */
const bash = (script: string, cwd: string, env: NodeJS.ProcessEnv = {}) => {
  const r = spawnSync('bash', ['-c', `source "${FUNCTIONS}"\n${script}`], { cwd, encoding: 'utf8', env: { ...process.env, ...env } });
  return { status: r.status, out: (r.stdout || '') + (r.stderr || '') };
};

test('the manifest names the platform, and every file it names ships', () => {
  assert.strictEqual(manifest.name, PLATFORM);
  const named = [...manifest.commands.files, ...manifest.scripts.functions, ...manifest.scripts.args, ...manifest.scripts.machine,
    ...manifest.ai.agents, ...manifest.ai.skills, ...manifest.ai.commands, ...manifest.ai.prompts, ...manifest.features];
  for (const f of named) assert.ok(fs.existsSync(path.join(PKG, f)), `${f} is in the package`);
  for (const f of named) assert.ok(pkg.files.includes(f.split('/')[0]), `${f} is published with the package`);
  assert.deepStrictEqual(manifest.commands.files.map((f: string) => path.basename(f)), COMMANDS);
  assert.deepStrictEqual(manifest.ai.agents.map((f: string) => path.basename(f, '.md')), AGENTS);
  assert.deepStrictEqual(manifest.ai.skills.map((f: string) => path.basename(f)), SKILLS);
  assert.deepStrictEqual(manifest.ai.commands.map((f: string) => path.basename(f, '.md')), AI_COMMANDS);
  assert.deepStrictEqual(manifest.ai.prompts.map((f: string) => path.basename(f, '.md')), PROMPTS);
  assert.deepStrictEqual(manifest.commands.types, ['sites'], 'the commands go to sites folders only');
  assert.deepStrictEqual(manifest.typeActions, { dokuwiki: ['sites', 'code'] });
  // The machine files land side by side (by their names) in core/scripts/plugins/dokuwiki/.
  assert.deepStrictEqual(manifest.scripts.machine.map((f: string) => path.basename(f)), ['dokuwiki-site.php', 'site.feature']);
  assert.deepStrictEqual(manifest.features, ['features/dokuwiki.feature', 'features/dokuwiki-runtimes.feature']);
  assert.strictEqual(manifest.featuresSite, 'cmd-dokuwiki-project.sh ci-dokuwiki --install --add-users --sample-content --runtime docker', 'CI builds a wiki on Docker Compose for the features');
  assert.strictEqual(pkg.dependencies, undefined, 'the plugin needs no other package at run time');
  assert.strictEqual(manifest.settingsFile, undefined, 'it has nothing to configure');
  assert.ok(manifest.summary.length <= 110, 'the catalogue line shows at most 110 characters');
});

test('every command finds the workspace by itself, names its folder, and sources its args from where the installer puts them', () => {
  for (const f of manifest.commands.files) {
    const src = read(f);
    assert.match(src, /^#!\/usr\/bin\/env bash/, `${f} is a bash script`);
    assert.match(src, /WORKSPACE_SCRIPTS="\$\{WORKSPACE_SCRIPTS:-\$\(cd "\$\(dirname "\$\{BASH_SOURCE\[0\]\}"\)\/\.\.\/core\/scripts" && pwd\)\}"/, `${f} locates the tooling from its own path`);
    assert.match(src, /workspace\.__WORKSPACE__\.settings\.yml/, `${f} loads the settings of the folder it is installed into`);
    assert.match(src, /source \$\{WORKSPACE_SCRIPTS\}\/plugins\/dokuwiki\/args\/arg-[a-z-]+\.sh \|\| exit 1 ;/, `${f} reads its arguments from the plugin's args`);
    const last = src.trim().split('\n').pop() as string;
    assert.match(FUN, new RegExp(`^function ${last.replace(/ ;$/, '')}\\(\\)`, 'm'), `${f} ends by calling a function the plugin defines`);
  }
  assert.match(read('commands/cmd-dokuwiki-project.sh'), /^# workspace-name: DokuWiki \(wiki\)$/m, 'the builder carries the name the Build list shows');
  assert.doesNotMatch(read('commands/cmd-tools-dokuwiki-cli.sh'), /^# workspace-name:/m, 'a tool is not a builder');
});

test('every shell script parses', () => {
  for (const f of [...manifest.commands.files, ...manifest.scripts.functions, ...manifest.scripts.args]) {
    const r = spawnSync('bash', ['-n', path.join(PKG, f)], { encoding: 'utf8' });
    assert.strictEqual(r.status, 0, `${f}: ${r.stderr}`);
  }
});

const PHP = spawnSync('php', ['--version'], { encoding: 'utf8' }).status === 0;

test('the site script parses', { skip: PHP ? false : 'no php on this machine (the workspace runs PHP in containers only); the CI runner has one' }, () => {
  const r = spawnSync('php', ['-l', path.join(PKG, 'scripts/dokuwiki-site.php')], { encoding: 'utf8' });
  assert.strictEqual(r.status, 0, r.stdout + r.stderr);
});

test('the release is pinned: the archive of the release, its digest checked, and nothing put in place when it differs', () => {
  assert.match(FUN, /^readonly DOKUWIKI_RELEASE='2026-07-14c';$/m);
  assert.match(FUN, /^readonly DOKUWIKI_SHA256='[0-9a-f]{64}';$/m);
  assert.match(FUN, /^readonly DOKUWIKI_DOWNLOAD="https:\/\/github\.com\/dokuwiki\/dokuwiki\/releases\/download\/release-\$\{DOKUWIKI_RELEASE\}\/dokuwiki-\$\{DOKUWIKI_RELEASE\}\.tgz";$/m);
  const fetch = fn('dokuwiki_fetch');
  assert.match(fetch, /for i in 1 2 3 4 5 ; do/, 'the download is tried again');
  assert.match(fetch, /sha256sum -c/, 'the digest is checked');
  assert.ok(fetch.indexOf('sha256sum -c') < fetch.indexOf('tar -xzf'), 'before anything is unpacked');
  assert.match(fetch, /nothing is put in place/);
});

test('an archive that is not the pinned one is refused, and nothing is put in place', () => {
  const d = folder();
  fs.mkdirSync(path.join(d, 'dokuwiki'));
  // curl answers with a file that is not the release.
  const r = bash(`curl() { local o="" ; while [ $# -gt 0 ] ; do [ "$1" = -o ] && o="$2" ; shift ; done ; echo not-the-release > "$o" ; }\ndokuwiki_fetch "${d}"`, d);
  assert.notStrictEqual(r.status, 0);
  assert.match(r.out, /is not the one this plugin pins/);
  assert.ok(!fs.existsSync(path.join(d, 'web')), 'web/ was not made');
  assert.ok(!fs.existsSync(path.join(d, 'dokuwiki', 'release.tgz')), 'the wrong archive was removed');
});

test('the wiki is set up as its installer would, the workspace account its superuser, with no database and a capped web container', () => {
  const install = fn('dokuwiki_install');
  assert.match(install, /dokuwiki_json_accounts \| dokuwiki_site configure/);
  assert.match(install, /\$\{account_name\}.*\$\{account_pass\}.*admin,user/s, 'the workspace account, its password on the input, in the admin group');
  assert.match(fn('dokuwiki_site'), /ddev exec "php \/var\/www\/html\/\$\{DOKUWIKI_FILES\}\/dokuwiki-site\.php /, 'the script runs in the web container');
  const build = fn('dokuwiki_build');
  assert.strictEqual((build.match(/--omit-containers=db/g) || []).length, 2, 'no database on any runtime');
  assert.match(build, /--webserver-type=apache-fpm/, 'Apache, whose .htaccess files keep data\/ and conf\/ to the wiki');
  assert.match(fn('dokuwiki_write_config'), /mem_limit: 1g/, 'the web container is capped at 1 GB on DDEV');
});

test('the build refuses what it should, and the runtimes it is not proven on, before anything is changed', () => {
  const build = fn('dokuwiki_build');
  const changes = build.indexOf('drop_database');
  for (const refusal of [
    /DokuWiki builds on DDEV, Docker Compose and Podman for now/,
    /This plugin builds DokuWiki \$\{DOKUWIKI_RELEASE\}, the release it pins/,
    /--add-users needs --install/,
    /--sample-content needs --install and --add-users/,
    /the workspace account is named \$\{account_name\}|The workspace account is named \$\{account_name\}/,
    /must be small letters, digits and dashes/,
    /DokuWiki needs about \$\{DOKUWIKI_MEMORY_MB\} MB of free memory/,
  ]) {
    const at = build.search(refusal);
    assert.ok(at > 0, `the build says ${refusal}`);
    assert.ok(at < changes, `it says ${refusal} before anything is changed`);
  }
  assert.match(build, /case "\$\{runtime\}" in\n\s+ddev\|docker\|podman\) ;;/, 'DDEV, Docker Compose and Podman only');
});

test('the functions carry the names the core\'s tools look for, and the default accounts with their groups', () => {
  for (const name of ['set_dokuwiki_users', 'add_dokuwiki_users', 'cancel_dokuwiki_users', 'testing_configure_dokuwiki', 'dokuwiki_build', 'dokuwiki_cli_tool']) {
    assert.match(FUN, new RegExp(`^function ${name}\\(\\) \\{`, 'm'), `${name} is defined`);
  }
  const r = bash('set_dokuwiki_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; g="user_${u}_groups" ; m="user_${u}_mail" ; echo "${!n} ${!g} ${!m}" ; done', folder());
  assert.strictEqual(r.status, 0, r.out);
  assert.deepStrictEqual(r.out.trim().split('\n'), ['administrator admin,user administrator@example.com', 'editor user editor@example.com', 'reader readers reader@example.com']);
  assert.match(fn('cancel_dokuwiki_users'), /dokuwiki_site cancel/);
});

test('the accounts travel on the site script\'s input as JSON, never on a command line', () => {
  const r = bash('set_dokuwiki_users ; DOKUWIKI_ROWS="$(dokuwiki_rows)" dokuwiki_json_accounts', folder());
  assert.strictEqual(r.status, 0, r.out);
  const json = JSON.parse(r.out);
  assert.strictEqual(json.title, 'Webship test wiki');
  assert.deepStrictEqual(json.accounts.map((a: { login: string, groups: string, name: string }) => `${a.login} ${a.name} ${a.groups}`), ['administrator Administrator admin,user', 'editor Editor user', 'reader Reader readers']);
  assert.match(fn('add_dokuwiki_users'), /DOKUWIKI_ROWS="\$\(dokuwiki_rows\)" dokuwiki_json_accounts \| dokuwiki_site accounts/);
});

test('the site script reads its secrets on its input, hashes passwords with bcrypt, and writes through the wiki\'s own functions', () => {
  assert.match(SITE, /stream_get_contents\(STDIN\)/, 'what it reads comes on its input');
  assert.match(SITE, /password_hash\(\$password, PASSWORD_BCRYPT\)/, 'the passwords as the wiki hashes them (bcrypt)');
  assert.match(SITE, /\[:\\n\]/, 'a field the accounts file cannot hold is refused');
  assert.match(SITE, /saveWikiText\(/, 'the pages are saved with the wiki\'s own function: their revisions and history');
  assert.match(SITE, /\$conf\['updatecheck'\] = 0;/, 'no update check');
  assert.match(SITE, /@unlink\("\$dir\/install\.php"\)/, 'install.php removed, as the installer asks');
  assert.match(SITE, /'\/sandbox'/, 'the tidy removes the sandbox namespace');
});

test('the testing setup adds the pack, the users registry and the wiki to cucumber.js once, and keeps what is there', () => {
  const d = folder();
  fs.writeFileSync(path.join(d, 'package.json'), JSON.stringify({ name: 'site', devDependencies: { 'webship-js': '^2.0.20' } }));
  fs.writeFileSync(path.join(d, 'cucumber.js'), [
    'module.exports = {',
    '  default: {',
    '    require: [',
    "      'node_modules/webship-js/tests/step-definitions/**/*.js',",
    '    ],',
    '    worldParameters: {',
    "      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',",
    "      javascript: { mode: 'warn', levels: ['error'] },",
    '    },',
    '  },',
    '};',
    '',
  ].join('\n'));
  fs.mkdirSync(path.join(d, 'dokuwiki'));
  fs.writeFileSync(path.join(d, 'dokuwiki', 'env'), 'DOKUWIKI_URL=https://teamwiki.ddev.site\n');
  const stubs = 'dokuwiki_is_project() { return 0 ; }\ndokuwiki_wait() { return 0 ; }\nadd_dokuwiki_users() { return 0 ; }\n';
  const first = bash(`${stubs}WORKSPACE_SCRIPTS=/nowhere testing_configure_dokuwiki "${d}"`, d);
  assert.strictEqual(first.status, 0, first.out);
  const pkgJson = JSON.parse(fs.readFileSync(path.join(d, 'package.json'), 'utf8'));
  assert.strictEqual(pkgJson.devDependencies['@webship-js/dokuwiki-steps'], '^2.0.0');
  const once = fs.readFileSync(path.join(d, 'cucumber.js'), 'utf8');
  assert.match(once, /'node_modules\/@webship-js\/dokuwiki-steps\/tests\/step-definitions\/\*\*\/\*\.js',/);
  assert.match(once, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/);
  assert.match(once, /fixtures: process\.env\.WIKI_FIXTURES \|\| 'node_modules\/@webship-js\/dokuwiki-steps\/tests\/fixtures',/);
  assert.match(once, /javascript: \{ ignore: 'dont-panic-if-you-see-this-in-your-logs', mode: 'warn'/, 'the console line of the security check is ignored');
  assert.match(once, /manager: process\.env\.MANAGER \|\| 'administrator',/);
  for (const handle of ['administrator', 'editor', 'reader']) {
    assert.match(once, new RegExp(`${handle}: \\{ username: process\\.env\\.WIKI_${handle.toUpperCase()}_USER \\|\\| '${handle}', password: process\\.env\\.WIKI_${handle.toUpperCase()}_PASSWORD \\|\\| '[^']+' \\},`));
  }
  assert.match(once, /process\.env\.LAUNCH_URL \|\| 'https:\/\/teamwiki\.ddev\.site'/, 'the address of the wiki');
  // A cucumber.js with no javascript block of its own gets one with the ignored line alone.
  const e = folder();
  fs.writeFileSync(path.join(e, 'package.json'), JSON.stringify({ name: 'site' }));
  fs.writeFileSync(path.join(e, 'cucumber.js'), "module.exports = {\n  default: {\n    require: [\n      'node_modules/webship-js/tests/step-definitions/**/*.js',\n    ],\n    worldParameters: {\n    },\n  },\n};\n");
  fs.mkdirSync(path.join(e, 'dokuwiki'));
  assert.strictEqual(bash(`${stubs}WORKSPACE_SCRIPTS=/nowhere testing_configure_dokuwiki "${e}"`, e).status, 0);
  assert.match(fs.readFileSync(path.join(e, 'cucumber.js'), 'utf8'), /^\s+javascript: \{ ignore: 'dont-panic-if-you-see-this-in-your-logs' \},$/m);
  const second = bash(`${stubs}WORKSPACE_SCRIPTS=/nowhere testing_configure_dokuwiki "${d}"`, d);
  assert.strictEqual(second.status, 0, second.out);
  assert.strictEqual(fs.readFileSync(path.join(d, 'cucumber.js'), 'utf8'), once, 'a second run changes nothing');
});

test('the CLI tool\'s --run takes a script of the wiki\'s bin/ folder and its options, nothing else', () => {
  const tool = fn('dokuwiki_cli_tool');
  assert.match(tool, /dokuwiki_exec "php bin\/\$\{RUN\}"/);
  const pattern = '^[a-z][a-z0-9_-]*\\.php([[:space:]]+--?[A-Za-z0-9=._/:@-]+|[[:space:]]+[A-Za-z0-9._:/-]+)*$';
  assert.ok(tool.includes(pattern), 'a pattern guards it');
  const ok = (cmd: string) => bash(`[[ "${cmd}" =~ ${pattern} ]] && echo yes || echo no`, folder()).out.trim();
  assert.strictEqual(ok('indexer.php -q'), 'yes');
  assert.strictEqual(ok('wantedpages.php projects'), 'yes');
  assert.strictEqual(ok('indexer.php; rm -rf /'), 'no');
  assert.strictEqual(ok('indexer.php && id'), 'no');
  assert.strictEqual(ok('../conf/local.php'), 'no');
});

test('the assistant is told how to build, test and tidy a wiki, and which agent does what', () => {
  const text = assistantContext();
  for (const s of ['cmd-dokuwiki-project.sh <name> --install --add-users --sample-content', 'cmd-tools-dokuwiki-cli.sh <name>', '--tidy', '--index',
    'administrator (the admin group)', 'no database', 'dokuwiki-site-builder', 'dokuwiki-tester', 'dokuwiki-scenarios', '/dokuwiki-test <wiki>', 'dokuwiki-build-and-test']) {
    assert.ok(text.includes(s), `it says ${s}`);
  }
});

test('the docs say container-based, name only what ships, and carry no personal value', () => {
  const readme = read('README.md');
  assert.match(readme.replace(/\s+/g, ' '), /container-based \(DDEV by default\)/);
  for (const name of [...COMMANDS, ...AGENTS, ...SKILLS, ...AI_COMMANDS, ...PROMPTS]) assert.ok(readme.includes(name), `the README names ${name}`);
  for (const f of ['README.md', 'scripts/functions/fun-dokuwiki.sh', 'scripts/dokuwiki-site.php', 'src/index.ts']) {
    const src = read(f);
    assert.doesNotMatch(src, /\/home\/[a-z]/, `${f} names no home folder`);
    for (const m of src.match(/[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[a-z]{2,}/g) || []) assert.match(m, /@example\.(com|org)$/, `${f}: ${m} is not an example address`);
  }
});
