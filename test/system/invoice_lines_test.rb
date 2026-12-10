require "application_system_test_case"

class InvoiceLinesTest < ApplicationSystemTestCase
  test "browse invoice_lines and open an existing record" do
    assert_workspace_resource invoice_lines(:line_one)
  end
end
