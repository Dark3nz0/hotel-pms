@FN-1 @FN-2 @wip
Feature: Folio postings are append-only
  A posting is never edited or deleted. A mistake is corrected with a reversal, which is a new posting, so the history
  shows what happened.

  Background:
    Given a checked-in guest with an open folio "{{folio}}"

  Scenario: A charge raises the balance
    When I send POST to "/api/v1/folios/{{folio}}/postings" with JSON
      """
      {"transactionCode": "ROOM", "description": "Night 1", "amount": {"amount": "1000.0000", "currency": "MXN"}}
      """
    Then the response status is 201
    When I send GET to "/api/v1/folios/{{folio}}"
    Then the JSON at "$.balance.amount" equals "1000.0000"

  Scenario: A posting cannot be changed or deleted
    Given I send POST to "/api/v1/folios/{{folio}}/postings" with JSON
      """
      {"transactionCode": "ROOM", "description": "Night 1", "amount": {"amount": "500.0000", "currency": "MXN"}}
      """
    And I remember the JSON at "$.id" as "posting"
    When I send PUT to "/api/v1/folios/{{folio}}/postings/{{posting}}" with JSON
      """
      {"amount": {"amount": "1.0000", "currency": "MXN"}}
      """
    Then the response status is 405
    When I send DELETE to "/api/v1/folios/{{folio}}/postings/{{posting}}"
    Then the response status is 405

  Scenario: A reversal cancels the charge and keeps both rows
    Given I send POST to "/api/v1/folios/{{folio}}/postings" with JSON
      """
      {"transactionCode": "ROOM", "description": "Night 1", "amount": {"amount": "750.0000", "currency": "MXN"}}
      """
    And I remember the JSON at "$.id" as "posting"
    When I send POST to "/api/v1/folios/{{folio}}/postings/{{posting}}/reverse" with JSON
      """
      {"reason": "posted by mistake"}
      """
    Then the response status is 201
    When I send GET to "/api/v1/folios/{{folio}}"
    Then the JSON at "$.balance.amount" equals "0.0000"
    And the JSON at "$.postings" has 2 items
