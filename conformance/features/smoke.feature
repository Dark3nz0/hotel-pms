@smoke
Feature: The system under test is reachable
  The only thing the suite needs from an implementation is a URL. This feature fails fast when the URL is wrong.

  Scenario: The health endpoint answers
    When I send GET to "/actuator/health"
    Then the response status is 200
    And the JSON at "$.status" equals "UP"
