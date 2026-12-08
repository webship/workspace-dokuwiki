@site
Feature: The pages and the history of the test wiki
  A first feature of a DokuWiki of the Webship Workspace, placed by the testing setup: a visitor reads a page and its
  history, the reader is refused the private namespace, and the editor writes a page of the sandbox namespace (put back
  at the end). It passes on a wiki built with --install --add-users --sample-content; add your own features beside it.

  Scenario: A page and its sections
    Given I am not logged in
    When I open the page "projects:alpha"
    Then the page heading should be "Project Alpha"
    And the page should have the section "Schedule"
    And the page should be last modified by "administrator"

  Scenario: Who changed the page, and what changed
    Given I am not logged in
    When I open the history of the page "projects:alpha"
    Then the history should list the revision "First draft" by "editor"
    When I compare the revisions "First draft" and "Added the schedule"
    Then the changes should show "===== Schedule =====" added

  Scenario: The private namespace is refused to the reader
    Given I am a logged in user with the "reader" user
    Then I should be refused access to the page "private:plans"

  Scenario: The editor writes a page
    Given I am a logged in user with the "editor" user
    And the page "sandbox:first-note" does not exist
    When I edit the page "sandbox:first-note"
    And I set the wikitext to "A first note."
    And I save the page with the summary "First note"
    Then the page should be created
    And the page text should contain "A first note."
