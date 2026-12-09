require_relative "../../../support/bulk_action_requests"

class BulkActions::InvoiceLines::BulkEditControllerTest < BulkActionRequestTest
  test "applies quantity and decimal price to just the selected lines" do
    selected = [invoice_lines(:line_one), invoice_lines(:line_two)]
    untouched = invoice_lines(:line_three)

    assert_difference("AuditEvent.count", 2) do
      submit_bulk_edit bulk_actions_invoice_lines_bulk_edit_index_path, selected, unit_price: "0.29", quantity: 3
    end
    assert_response :success
    assert_equal([3, 3], selected.map { |line| line.reload.quantity })
    assert_equal [BigDecimal("0.87"), BigDecimal("0.87")], selected.map(&:total_price)
    assert_equal 1, untouched.reload.quantity
    assert_equal BigDecimal("0.99"), untouched.unit_price
    selected.each { |line| assert_bulk_audit(line, "update", :quantity, :unit_price) }
  end

  test "rejects clearing a required unit price" do
    line = invoice_lines(:line_one)

    assert_no_difference("AuditEvent.count") do
      submit_bulk_edit bulk_actions_invoice_lines_bulk_edit_index_path, [line], unit_price: ""
    end
    assert_response :unprocessable_entity
    assert_equal BigDecimal("0.99"), line.reload.unit_price
  end
end
