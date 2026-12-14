@FN-5 @MX-1 @MX-2 @wip
Feature: Invoices and CFDI
  Every charge is invoiced exactly once. Stamping goes through a PAC asynchronously; a stamped CFDI is never edited,
  only cancelled with a reason code.
  Runs against the mock PAC provider, which proves our behaviour, not the real SAT (see docs/integrations/CFDI-PAC.md).

  Background:
    Given a checked-out guest with a settled folio "{{folio}}" and a valid fiscal profile

  Scenario: An invoice is stamped asynchronously
    When I send POST to "/api/v1/folios/{{folio}}/invoices" with JSON
      """
      {"fiscalProfileId": "{{fiscal_profile}}"}
      """
    Then the response status is 202
    And I remember the JSON at "$.id" as "invoice"
    And within 20 seconds GET "/api/v1/invoices/{{invoice}}" has the JSON at "$.cfdi.status" equal to "STAMPED"
    And the JSON at "$.cfdi.uuid" exists

  Scenario: The same charges cannot be invoiced twice
    Given I send POST to "/api/v1/folios/{{folio}}/invoices" with JSON
      """
      {"fiscalProfileId": "{{fiscal_profile}}"}
      """
    When I send POST to "/api/v1/folios/{{folio}}/invoices" with JSON
      """
      {"fiscalProfileId": "{{fiscal_profile}}"}
      """
    Then the response status is 409

  Scenario: A stamped CFDI cannot be edited but can be cancelled with a reason
    Given I send POST to "/api/v1/folios/{{folio}}/invoices" with JSON
      """
      {"fiscalProfileId": "{{fiscal_profile}}"}
      """
    And I remember the JSON at "$.id" as "invoice"
    And within 20 seconds GET "/api/v1/invoices/{{invoice}}" has the JSON at "$.cfdi.status" equal to "STAMPED"
    When I send PUT to "/api/v1/invoices/{{invoice}}" with JSON
      """
      {"receiverName": "Changed"}
      """
    Then the response status is 405
    When I send POST to "/api/v1/invoices/{{invoice}}/cfdi/cancel" with JSON
      """
      {"reasonCode": "02"}
      """
    Then the response status is 202
    And within 20 seconds GET "/api/v1/invoices/{{invoice}}" has the JSON at "$.cfdi.status" equal to "CANCELLED"

  Scenario: Cancellation reason 01 requires the replacement UUID
    Given I send POST to "/api/v1/folios/{{folio}}/invoices" with JSON
      """
      {"fiscalProfileId": "{{fiscal_profile}}"}
      """
    And I remember the JSON at "$.id" as "invoice"
    And within 20 seconds GET "/api/v1/invoices/{{invoice}}" has the JSON at "$.cfdi.status" equal to "STAMPED"
    When I send POST to "/api/v1/invoices/{{invoice}}/cfdi/cancel" with JSON
      """
      {"reasonCode": "01"}
      """
    Then the response status is 422
