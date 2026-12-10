require "application_system_test_case"

class InvoicesTest < ApplicationSystemTestCase
  test "browse invoices and open an existing record" do
    assert_workspace_resource invoices(:invoice_one)
  end
end
