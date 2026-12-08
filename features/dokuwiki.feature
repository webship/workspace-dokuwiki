Feature: The DokuWiki plugin on the dashboard
  Once the plugin is activated and installed, the sites folders offer the DokuWiki builder, each AI folder lists the
  items of its kind the plugin ships, and Settings lists the plugin with its own page.

  # Settings lists every plugin that was added; the package and what the plugin ships are on its own page.
  Scenario: Settings lists the plugin, and its own page names its package and what it ships
    Given I am on "/settings"
     Then I should see "DokuWiki"
     When I go to "/settings/plugin/dokuwiki"
     Then I should see "@webship.co/workspace-dokuwiki"
      And I should see "cmd-dokuwiki-project.sh"
      And I should see "dokuwiki-site-builder"

  Scenario: A sites folder offers the DokuWiki builder
    Given I am on "/dev"
     Then "option[value='cmd-dokuwiki-project.sh']" should be attached

  # The AI folders are searched by name: with every plugin on, a folder lists more than one page of items.
  Scenario: The AI Agents folder lists the agents the plugin ships
    Given I am on "/ai-agents?q=dokuwiki-"
     Then I should see "dokuwiki-site-builder"
      And I should see "dokuwiki-tester"

  Scenario: The AI Skills folder lists the skill the plugin ships
    Given I am on "/ai-skills?q=dokuwiki-scenarios"
     Then I should see "dokuwiki-scenarios"

  Scenario: The AI Commands folder lists the command the plugin ships
    Given I am on "/ai-commands?q=dokuwiki-test"
     Then I should see "dokuwiki-test"

  Scenario: The AI Prompts folder lists the prompt the plugin ships
    Given I am on "/ai-prompts?q=dokuwiki-"
     Then I should see "dokuwiki-build-and-test"
