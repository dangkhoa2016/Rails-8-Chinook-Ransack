require_relative "../../../support/bulk_action_requests"

class BulkActions::Invoices::BulkEditControllerTest < BulkActionRequestTest
  test "updates the selected billing cities without moving customers or changing totals" do
    first = invoices(:invoice_one)
    second = invoices(:invoice_two)

    assert_difference("AuditEvent.count", 2) do
      submit_bulk_edit bulk_actions_invoices_bulk_edit_index_path, [first, second], billing_city: "Toronto"
    end
    assert_response :success
    assert_equal ["Toronto", "Toronto"], [first.reload.billing_city, second.reload.billing_city]
    assert_equal customers(:john_doe).id, first.customer_id
    assert_equal BigDecimal("0.99"), second.total
    assert_bulk_audit first, "update", :billing_city
    assert_bulk_audit second, "update", :billing_city
  end

  test "rejects clearing the billing address" do
    invoice = invoices(:invoice_one)

    assert_no_difference("AuditEvent.count") do
      submit_bulk_edit bulk_actions_invoices_bulk_edit_index_path, [invoice], billing_address: ""
    end
    assert_response :unprocessable_entity
    assert_equal "123 Main St", invoice.reload.billing_address
  end
end
