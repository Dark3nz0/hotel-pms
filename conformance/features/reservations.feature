@FO-1 @FO-2 @FO-7 @wip
Feature: Reservations and availability
  A room type has a number of rooms. Every booking takes one per night; the system never sells more than exist,
  even when requests arrive at the same time.
  Paths and payloads are proposals until pms-v1.yaml exists.

  Background:
    Given a property with a room type "{{uid}}-STD" that has 1 room available from "{{day}}" for 3 nights

  Scenario: A booking confirms and takes availability
    When I send POST to "/api/v1/reservations" with JSON
      """
      {"propertyId": "{{property}}", "roomTypeId": "{{room_type}}", "arrival": "{{day}}", "departure": "{{day+2}}",
       "adults": 2, "guest": {"firstName": "María", "lastName": "{{uid}}"}}
      """
    Then the response status is 201
    And the JSON at "$.status" equals "CONFIRMED"
    And the JSON at "$.confirmationNumber" exists
    When I send GET to "/api/v1/properties/{{property}}/availability?from={{day}}&to={{day+3}}&roomTypeId={{room_type}}"
    Then the JSON at "$.nights[?(@.date=='{{day}}')].available" equals 0
    And the JSON at "$.nights[?(@.date=='{{day+2}}')].available" equals 1

  Scenario: Two simultaneous bookings for the last room: exactly one wins
    When I send 2 parallel POST requests to "/api/v1/reservations" with JSON
      """
      {"propertyId": "{{property}}", "roomTypeId": "{{room_type}}", "arrival": "{{day}}", "departure": "{{day+1}}",
       "adults": 1, "guest": {"firstName": "Race", "lastName": "{{uid}}"}}
      """
    Then exactly 1 of the parallel responses have status 201
    And exactly 1 of the parallel responses have status 409
    When I send GET to "/api/v1/properties/{{property}}/availability?from={{day}}&to={{day+1}}&roomTypeId={{room_type}}"
    Then the JSON at "$.nights[0].available" equals 0

  Scenario: Cancelling a booking gives the room back
    Given I send POST to "/api/v1/reservations" with JSON
      """
      {"propertyId": "{{property}}", "roomTypeId": "{{room_type}}", "arrival": "{{day}}", "departure": "{{day+1}}",
       "adults": 1, "guest": {"firstName": "Ana", "lastName": "{{uid}}"}}
      """
    And I remember the JSON at "$.id" as "reservation"
    When I send POST to "/api/v1/reservations/{{reservation}}/cancel"
    Then the response status is 200
    And the JSON at "$.status" equals "CANCELLED"
    When I send GET to "/api/v1/properties/{{property}}/availability?from={{day}}&to={{day+1}}&roomTypeId={{room_type}}"
    Then the JSON at "$.nights[0].available" equals 1

  Scenario: The cancellation policy in force at booking time applies, not the one in force later
    Given I send POST to "/api/v1/reservations" with JSON
      """
      {"propertyId": "{{property}}", "roomTypeId": "{{room_type}}", "arrival": "{{day}}", "departure": "{{day+1}}",
       "adults": 1, "guest": {"firstName": "Pol", "lastName": "{{uid}}"}}
      """
    And I remember the JSON at "$.id" as "reservation"
    And I remember the JSON at "$.cancellationPolicy.code" as "policy_at_booking"
    When the property changes its cancellation policy to "NON_REFUNDABLE"
    And I send POST to "/api/v1/reservations/{{reservation}}/cancel"
    Then the JSON at "$.cancellationPolicy.code" equals "{{policy_at_booking}}"
