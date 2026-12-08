@edit
Feature: Editing a page and uploading a file
  The editor writes a page of the sandbox namespace and uploads a picture there; the wiki refuses blocked words and a
  page another account is editing. What a scenario changes is put back at its end.

  Scenario: A new page is written, previewed and saved
    Given I am a logged in user with the "editor" user
    And the page "sandbox:note" does not exist
    When I edit the page "sandbox:note"
    And I set the wikitext to "A first line."
    And I add the wikitext "word"
    And I select "word" in the editor
    And I press the "Bold Text" button of the toolbar
    Then the wikitext should contain "**word**"
    When I preview the page
    Then the preview should show "A first line."
    When I save the page with the summary "First note"
    Then the page should be created
    And the page should be last modified by "editor"

  Scenario: Text with blocked words is refused and the editor keeps it
    Given I am a logged in user with the "editor" user
    And the page "sandbox:note" does not exist
    When I edit the page "sandbox:note"
    And I set the wikitext to "Buy wow gold here"
    And I save the page with the summary "Spam"
    Then the edit should be refused with "Your change was not saved because it contains blocked text (spam)."

  Scenario: A page another account is editing is locked
    Given I am a logged in user with the "editor" user
    And the page "sandbox:shared" has the text "Shared page."
    And another account is editing the page "sandbox:shared"
    When I edit the page "sandbox:shared"
    Then the page should be locked by "administrator"

  Scenario: A picture is uploaded and listed
    Given I am a logged in user with the "editor" user
    When I upload the file "upload-test.png" to the namespace "sandbox"
    Then the upload should succeed
    And the namespace "sandbox" should list the file "upload-test.png"
