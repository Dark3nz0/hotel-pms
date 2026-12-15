@testkit
Feature: The test kit that sets scenarios up works
  The conformance suite needs throw-away tenants with tokens and a controllable clock. They exist only when the
  application runs with the testkit profile (built with -Ptestkit). This feature proves them, so a broken kit fails
  here and not inside an unrelated scenario.

  Scenario: Two tenants get different tokens that resolve to their own tenant
    Given I send POST to "/test/tenants" with JSON
      """
      {"name": "{{uid}}-a"}
      """
    And I remember the JSON at "$.id" as "tenant_a"
    And I send POST to "/test/tenants/{{tenant_a}}/users" with JSON
      """
      {"email": "{{uid}}-a@example.test", "role": "front_desk"}
      """
    And I remember the JSON at "$.token" as "token_a"
    And I send POST to "/test/tenants" with JSON
      """
      {"name": "{{uid}}-b"}
      """
    And I remember the JSON at "$.id" as "tenant_b"
    And I send POST to "/test/tenants/{{tenant_b}}/users" with JSON
      """
      {"email": "{{uid}}-b@example.test"}
      """
    And I remember the JSON at "$.token" as "token_b"
    When I use the bearer token "{{token_a}}"
    And I send GET to "/test/whoami"
    Then the response status is 200
    And the JSON at "$.tenantId" equals "{{tenant_a}}"
    And the JSON at "$.role" equals "front_desk"
    When I use the bearer token "{{token_b}}"
    And I send GET to "/test/whoami"
    Then the JSON at "$.tenantId" equals "{{tenant_b}}"
    And the JSON at "$.role" equals "owner"

  Scenario: An unknown token is not accepted
    Given I use the bearer token "tk_does_not_exist"
    When I send GET to "/test/whoami"
    Then the response status is 401

  Scenario: A user cannot be created with an unknown role
    Given I send POST to "/test/tenants" with JSON
      """
      {"name": "{{uid}}"}
      """
    And I remember the JSON at "$.id" as "tenant"
    When I send POST to "/test/tenants/{{tenant}}/users" with JSON
      """
      {"email": "{{uid}}@example.test", "role": "god"}
      """
    Then the response status is 422

  Scenario: The clock can be frozen and released
    Given the test clock is set to "2100-01-01T12:00:00Z"
    When I send GET to "/test/clock"
    Then the JSON at "$.now" equals "2100-01-01T12:00:00Z"
    And the JSON at "$.frozen" equals true
    When I send DELETE to "/test/clock"
    Then the JSON at "$.frozen" equals false
