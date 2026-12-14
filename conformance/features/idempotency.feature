@PL-5 @wip
Feature: Idempotent creation
  A client that retries a create request with the same Idempotency-Key gets the same result and no duplicate.

  Background:
    Given a property with a room type "{{uid}}-STD" that has 5 rooms available from "{{day}}" for 3 nights

  Scenario: Retrying with the same key returns the same reservation
    Given I set the header "Idempotency-Key" to "{{uid}}-k1"
    And I send POST to "/api/v1/reservations" with JSON
      """
      {"propertyId": "{{property}}", "roomTypeId": "{{room_type}}", "arrival": "{{day}}", "departure": "{{day+1}}",
       "adults": 1, "guest": {"firstName": "Idem", "lastName": "{{uid}}"}}
      """
    And I remember the JSON at "$.id" as "first"
    When I send POST to "/api/v1/reservations" with JSON
      """
      {"propertyId": "{{property}}", "roomTypeId": "{{room_type}}", "arrival": "{{day}}", "departure": "{{day+1}}",
       "adults": 1, "guest": {"firstName": "Idem", "lastName": "{{uid}}"}}
      """
    Then the JSON at "$.id" equals "{{first}}"

  Scenario: The same key with a different request is rejected
    Given I set the header "Idempotency-Key" to "{{uid}}-k2"
    And I send POST to "/api/v1/reservations" with JSON
      """
      {"propertyId": "{{property}}", "roomTypeId": "{{room_type}}", "arrival": "{{day}}", "departure": "{{day+1}}",
       "adults": 1, "guest": {"firstName": "Idem", "lastName": "{{uid}}"}}
      """
    When I send POST to "/api/v1/reservations" with JSON
      """
      {"propertyId": "{{property}}", "roomTypeId": "{{room_type}}", "arrival": "{{day}}", "departure": "{{day+2}}",
       "adults": 2, "guest": {"firstName": "Other", "lastName": "{{uid}}"}}
      """
    Then the response status is 422
