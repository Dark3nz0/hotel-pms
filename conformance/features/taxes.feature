@MX-5 @wip
Feature: Taxes come from versioned rules
  IVA zone and the state lodging tax (ISH) are data with validity dates, never constants. The scenarios define their own
  test rates, so they stay valid when real rates change.

  Background:
    Given a property in state "CDMX" with IVA zone "general" and an ISH rule of 3.0 percent valid from "{{day}}"

  Scenario: A room night gets IVA and ISH lines from the rules in force
    Given the property has a room night price of "1000.0000" on "{{day}}"
    When a reservation stays the night of "{{day}}" and the room charge is posted
    Then the posting for the night has a tax line "IVA" with amount "160.0000"
    And the posting for the night has a tax line "ISH" with amount "30.0000"

  Scenario: A rule that is not yet valid is ignored
    Given the property has a room night price of "1000.0000" on "{{day-1}}"
    When a reservation stays the night of "{{day-1}}" and the room charge is posted
    Then the posting for the night has no tax line "ISH"

  Scenario: The border IVA zone uses its own rate
    Given the property changes to IVA zone "border_north" from "{{day}}"
    And the property has a room night price of "1000.0000" on "{{day}}"
    When a reservation stays the night of "{{day}}" and the room charge is posted
    Then the posting for the night has a tax line "IVA" with amount "80.0000"
