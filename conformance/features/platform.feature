@PL-1 @PL-2 @wip
Feature: Tenants are isolated from each other
  Every row belongs to one tenant. A user of tenant A never sees, changes or learns about the data of tenant B,
  not even that it exists (404, not 403).
  Paths and payloads below are proposals until pms-v1.yaml exists; update them with the OpenAPI spec.

  Background:
    Given the platform admin creates tenant "a" and tenant "b" with one user each
    And I use the bearer token "{{token_a}}"

  Scenario: A property created by tenant A is visible to tenant A
    When I send POST to "/api/v1/properties" with JSON
      """
      {"code": "{{uid}}-A1", "name": "Hotel A {{uid}}", "timeZone": "America/Mexico_City", "stateCode": "CDMX"}
      """
    Then the response status is 201
    And I remember the JSON at "$.id" as "property_a"
    When I send GET to "/api/v1/properties/{{property_a}}"
    Then the response status is 200
    And the JSON at "$.code" equals "{{uid}}-A1"

  Scenario: Tenant B cannot see or fetch tenant A's property
    Given I send POST to "/api/v1/properties" with JSON
      """
      {"code": "{{uid}}-A2", "name": "Hotel A2 {{uid}}", "timeZone": "America/Mexico_City", "stateCode": "CDMX"}
      """
    And I remember the JSON at "$.id" as "property_a"
    When I use the bearer token "{{token_b}}"
    And I send GET to "/api/v1/properties/{{property_a}}"
    Then the response status is 404
    When I send GET to "/api/v1/properties"
    Then the response status is 200
    And the JSON at "$.items[?(@.id=='{{property_a}}')]" does not exist

  Scenario: Two tenants may use the same property code
    Given I send POST to "/api/v1/properties" with JSON
      """
      {"code": "SAME", "name": "A", "timeZone": "America/Mexico_City", "stateCode": "CDMX"}
      """
    When I use the bearer token "{{token_b}}"
    And I send POST to "/api/v1/properties" with JSON
      """
      {"code": "SAME", "name": "B", "timeZone": "America/Mexico_City", "stateCode": "JAL"}
      """
    Then the response status is 201
