---
description: Test a DokuWiki wiki of the Webship Workspace with webship-js and the DokuWiki step pack — set the testing stack up when it is missing, match every step, run the suite (or one feature, or one tag) in the wiki's container, and report what passed and why anything failed.
argument-hint: '<wiki> [tests/features/<name>.feature | @tag]'
---

# /dokuwiki-test

Test the DokuWiki wiki named in: `$ARGUMENTS`

`$ARGUMENTS` stands for what was typed after the command. An AI CLI that does not fill it in reads the same from the
request: the name of the wiki, then, if anything, one feature path or one tag.

The first word is the wiki (its folder name in a sites folder of the workspace). What follows, if anything, narrows the
run: a path that starts with `tests/features/` is one feature (or one folder of features), a word that starts with `@`
is a tag expression. With nothing after the wiki, the whole suite runs. With no wiki at all, stop and ask for one: list
the candidates with `ls -d ~/workspace/*/*/dokuwiki/dokuwiki-site.php`.

The workspace is container-based (DDEV by default) and everything below runs in the project's containers through the
workspace's own command. Never run `npx cucumber-js`, `npx playwright` or `node` on the host for a wiki.

## 1. Find the wiki

```bash
ls -d ~/workspace/*/<wiki>/dokuwiki/dokuwiki-site.php
```

Work from that sites folder (`cd ~/workspace/<folder>`). A wiki built without `--install --add-users --sample-content`
has no accounts and no sample content to test: say so, and name the commands
(`bash cmd-tools-dokuwiki-cli.sh <wiki> --add-users`, then `--sample-content`). A wiki that is stopped is started by the
command that needs it; check `free -m` first: the builder asks for 512 MB of free memory.

## 2. Set the testing stack up, when it is missing

```bash
ls <wiki>/cucumber.js || bash cmd-tools-testing.sh <wiki>
```

The setup adds the step pack, the users registry (`administrator`, `editor`, `reader`), the managing account, the
folder of the files to upload, and a first feature, `tests/features/site.feature`.

## 3. Match every step, then run

```bash
bash cmd-tools-testing.sh <wiki> --dry-run                                  # every step matched, nothing run
bash cmd-tools-testing.sh <wiki> --run                                      # the whole suite
bash cmd-tools-testing.sh <wiki> --run --path tests/features/site.feature   # one feature
bash cmd-tools-testing.sh <wiki> --run --tags @edit                         # one tag
```

## 4. A run that was stopped

A run that was stopped half way can leave an edit lock, a draft, or a page or a file of the sandbox namespace:
`bash cmd-tools-dokuwiki-cli.sh <wiki> --tidy` removes them. `--add-users` gives the default accounts back their
passwords and groups; `--index` builds the search index again.

## 5. Report

The scenarios and steps that passed and failed, then for each failure: the step, its message and hint, the screenshot
the run kept, and what it means (a defect of the wiki, a scenario to fix, a lock another account held, or a refusal the
account should not have met: the reader is offered no "Edit this page"). A suite never creates an account, never
writes a password into a feature file, and never writes a platform name into a step phrase. For writing or fixing
scenarios, use the `dokuwiki-scenarios` skill or hand over to the `dokuwiki-tester` agent; for changing the wiki, to
`dokuwiki-site-builder`.

Before you write or change a scenario, or read a failed run, read the book *Automated Functional Testing Recipes* (its
`README.md`, then the matching chapter): `.claude/automated-functional-testing-recipes/` in the project,
`~/.claude/automated-functional-testing-recipes/`, or
https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
