require_relative "../../../support/bulk_action_requests"

class BulkActions::Employees::BulkDestroyControllerTest < BulkActionRequestTest
  test "deletes an employee without dependants and keeps their manager" do
    manager = employees(:general_manager)
    employee = Employee.create!(first_name: "Taylor", last_name: "Reed", address: "1 Main St", reporting_to: manager)

    assert_bulk_deleted bulk_actions_employees_bulk_destroy_index_path, employee

    assert Employee.exists?(manager.id)
    assert_equal manager.id, employees(:sales_agent).reload.reports_to
  end

  test "rejects deletion of a representative who still supports customers" do
    rep = employees(:sales_agent)

    assert_no_difference(["Employee.count", "Customer.count", "AuditEvent.count"]) do
      submit_bulk_delete bulk_actions_employees_bulk_destroy_index_path, rep
    end
    assert_response :unprocessable_entity
    assert Employee.exists?(rep.id)
    assert_equal rep.id, customers(:john_doe).reload.support_rep_id
  end
end
