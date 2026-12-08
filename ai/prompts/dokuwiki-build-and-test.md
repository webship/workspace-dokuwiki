Build a DokuWiki wiki with its default accounts and sample content in a sites folder and prove it with its first webship-js feature.

The text between the triple quotes is plain: it can be given to another AI command-line assistant as it is.

```
claude --permission-mode bypassPermissions """
Build the DokuWiki wiki named <name> with its default accounts and the sample content in this sites folder and test it with webship-js
# ~/workspace/<dev|test|sandboxes|demos> · https://<name>.ddev.site · container-based (DDEV by default)
# the builder deletes a project of the same name first: stop if <name> is a wiki somebody still needs
# check free -m and df -h / first (the builder fetches the release archive and asks for 512 MB of free memory), build one wiki at a time
# nothing on the host: no tool of the wiki outside the containers; no hosted service, no account anywhere, no extension from the Extension Manager
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
# a pull request of this work: its Checkpoints list last; "Reviewed by a human" and "Code review by maintainers" are never ticked by an agent

1. bash cmd-dokuwiki-project.sh <name> --install --add-users --sample-content
   (DokuWiki 2026-07-14c from the release archive the plugin pins, its digest checked, on the php stack with no database, set up as its installer would with the update check off, the workspace account its superuser, the default accounts administrator, editor and reader, pages with several revisions, a media file, a private namespace and the search index)
2. bash cmd-tools-dokuwiki-cli.sh <name>
   tell me what the wiki is, its release, its address and its counts
3. bash cmd-tools-testing.sh <name>
   webship-js, the step pack, the users registry and tests/features/site.feature
4. bash cmd-tools-testing.sh <name> --dry-run --path tests/features/site.feature
5. bash cmd-tools-testing.sh <name> --run --path tests/features/site.feature

If a command fails, show the line that failed and stop. Do not retry with other flags.
When the feature is green: the address, the release, how many scenarios and steps passed.
Then ask me whether to keep the wiki or remove it with: bash cmd-tools-remove.sh <name>
"""
```
