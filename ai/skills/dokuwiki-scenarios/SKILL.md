---
name: dokuwiki-scenarios
description: Write webship-js scenarios for a DokuWiki wiki (the open-source wiki that keeps its pages in files) of the Webship Workspace from phrases that exist — the DokuWiki step pack's steps by area (logging in and out and the refusals, pages and namespaces, the editor with its toolbar, preview and refusals, old revisions and the diff, recent changes, search and the sitemap, the media manager, access refusals, the administration and the user manager, the system check and error pages), the sample content they read, and the traps found on real wikis. Use when writing or fixing a DokuWiki scenario.
---

# dokuwiki-scenarios

Scenarios for a wiki built with the DokuWiki plugin (`bash cmd-dokuwiki-project.sh <wiki> --install --add-users
--sample-content`) in a container-based workspace (DDEV by default), tested with webship-js and
`@webship-js/dokuwiki-steps` once `bash cmd-tools-testing.sh <wiki>` set the project up. Every phrase below exists in
the pack or in webship-js; a scenario names no platform.

## Accounts

- `Given I am a logged in user with the "editor" user`. `administrator` is the superuser (the administration, deleting
  files), `editor` edits and uploads everywhere and reads the private namespace, `reader` reads the public pages only.
  `Given I am not logged in` is a visitor.
- The accounts are made by the build (`cmd-tools-dokuwiki-cli.sh <wiki> --add-users`); a suite never creates or deletes
  one, and never writes a password: it logs in by the handle.

## Phrases by area

| Area | Steps |
| --- | --- |
| Session | `I am a logged in user with the "editor" user`, `I log in with the "reader" user`, `I log in as "…" with the password "…"`, `I am not logged in`, `I should be logged in with the "editor" user`, `I log out of the wiki`, `I should not be logged in`, `the login should be refused with "…"`, `I try to register the login "editor" with the name "…" and the e-mail "…"`, `the registration should be refused with "…"`, `I open my profile`, `the wiki should make no outside requests` |
| Pages | `I open the page "projects:alpha"`, `I open the page "start" with the action "check"`, `I should see the page "…"`, `the page heading should be "…"`, `the page text should contain "…"`, `the page should have the section "…"`, `the table of contents should list "…"`, `I follow "…" in the table of contents`, `I should be at the section "…"`, `the page should link to the page "…"`, `I follow the link to the page "…"`, `the page should be in the namespace "…"`, `the page should not exist yet` (`anymore`), `the page tools should offer "…"`, `the page should be last modified by "…"` |
| Access | `I should be refused access to the page "private:plans"` (`should not be refused`), `the page "…" should be read only` (`should not be read only`) |
| Editing | `I edit the page "sandbox:note"`, `I edit the section "…"`, `I set the wikitext to "…"` (`to:` with a doc string), `I add the wikitext "…"`, `I select "…" in the editor`, `I press the "Bold Text" button of the toolbar`, `the wikitext should contain "…"`, `I preview the page`, `the preview should show "…"`, `I save the page as a minor edit with the summary "…"`, `I cancel the edit`, `the edit should be saved`, `the page should be created`, `the edit should be refused with "…"`, `another account is editing the page "…"`, `the page should be locked by "…"`, `the page "…" has the text "…"`, `the page "…" does not exist` |
| History | `I open the history of the page "…"`, `the history should list the revision "…" by "…"`, `the history should list 3 revisions`, `the newest revision should be "…"`, `the revision "…" should be a minor change`, `I compare the revisions "…" and "…"`, `I compare the revision "…" with the current one`, `I show the differences inline`, `the changes should show "…" added` (`removed`), `the comparison should be between "…" and "…"`, `I open the revision "…"`, `I should see an old revision of the page`, `I restore this revision`, `I open the recent changes of pages`, `the recent changes should show a change to "…" with the summary "…" by "…"` |
| Search and sitemap | `I type "alph" in the search box`, `the search suggestions should list "alpha (projects)"`, `I search for "…"`, `the search results should list the page "…"`, `the search result "…" should mention "…"`, `I open the sitemap`, `I open the namespace "…" in the sitemap`, `the sitemap should list the page "…"` (`the namespace "…"`) |
| Media | `I open the media manager at the namespace "…"`, `I upload the file "upload-test.png" to the namespace "sandbox"`, `the upload should succeed`, `the upload should be refused with "…"`, `the namespace "…" should list the file "…"`, `I open the media file "…"`, `the media file should show "Width" as "…"`, `the media file should offer "Delete"`, `I delete the media file`, `the media manager should not offer the upload to the namespace "…"` |
| Administration | `I open the administration`, `I open "User Manager" in the administration`, `the administration should list "…"`, `the user manager should list the account "…" in the group "…"`, `the user manager should show 3 accounts`, `I filter the user manager by the login "…"`, `I try to add the account "…" with the password "…" and the confirmation "…"`, `the account should not be added, with "…"`, `the access rule for "private:*" and "@user" should be "Upload"`, `the setting "title" should be "…"` |
| Errors | `the wiki should show the error "Action unknown: debug"` (`the success "…"`, `the info "…"`), `the wiki should show no error`, `the wiki should not serve "/conf/users.auth.php"`, `the media file "…" should not be found` |

## The sample content

`--sample-content` adds the pages `start` (four headings, so a table of contents), `projects:start`, `projects:alpha`
(three revisions: "First draft" and "Added the schedule" by editor, "Moved the start and added the team" by
administrator), `projects:beta` (it shows `projects:diagram.png`), `private:plans` (for the `user` group only), the
media file `projects:diagram.png` (128 by 128), and the search index. A suite reads them and never changes them; its
own pages go in the `sandbox` namespace.

## Traps found on real wikis

- A page is named by its id with its namespaces; the wiki writes ids in lower case with underscores.
- The wiki locks a page while an account has its editor open: cancel an editor you opened (the pack cancels one left
  open at the end of a scenario).
- A save with no change makes no revision; a save with no text deletes the page, and its history stays: count revisions
  only on pages a suite never writes.
- A wrong password and an error page answer 403 or 404: tag such a scenario `@js-off`.
- "Restore" asks "Really restore this version?"; logging out needs the "Log Out" link's own token.
- The search reads an index: build it after writing pages outside the browser (`--index`).
- The private namespace shows in the sitemap to every account; its pages do not.

## Whole features

`examples/` holds three features that pass on a wiki built with `--install --add-users --sample-content`: the session
(`session.feature`), pages and history (`pages-and-history.feature`) and editing and media (`edit-and-media.feature`).

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For a wiki.** Start with `ch10-authentication-authorization.md` (logins, refusals and what each role may do),
  `ch07-waiting-dynamic-content.md` (waiting on the app's own signals) and `ch26-testing-cms-applications.md`
  (content made and removed, roles, a workflow across roles).
