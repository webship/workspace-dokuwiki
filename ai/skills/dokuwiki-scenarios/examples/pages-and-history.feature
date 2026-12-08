@pages
Feature: Pages, access and the history
  A visitor reads a page and its history, the reader is refused the private namespace, and two revisions are compared.

  Scenario: The start page shows its sections and table of contents
    Given I am not logged in
    When I open the page "start"
    Then the page heading should be "Welcome to the Webship test wiki"
    And the page should have the section "Projects"
    And the table of contents should list "Contact"
    And the page should link to the page "projects:alpha"

  Scenario: The reader may read the public pages, not the private ones
    Given I am a logged in user with the "reader" user
    Then I should not be refused access to the page "projects:alpha"
    And the page "projects:alpha" should be read only
    And I should be refused access to the page "private:plans"

  Scenario: Two revisions are compared side by side and inline
    Given I am not logged in
    When I open the history of the page "projects:alpha"
    And I compare the revisions "First draft" and "Added the schedule"
    Then the comparison should be between "First draft" and "Added the schedule"
    And the changes should show "===== Schedule =====" added
    When I show the differences inline
    Then the changes should show "The work starts in spring." added
