require_relative "../../../support/bulk_action_requests"

class BulkActions::Employees::BulkEditControllerTest < BulkActionRequestTest
  test "updates selected employees and preserves reporting relationships" do
    manager = employees(:general_manager)
    agent = employees(:sales_agent)

    assert_difference("AuditEvent.count", 2) do
      submit_bulk_edit bulk_actions_employees_bulk_edit_index_path, [manager, agent], title: "Catalog Support"
    end
    assert_response :success
    assert_equal "Catalog Support", manager.reload.title
    assert_equal "Catalog Support", agent.reload.title
    assert_equal manager.id, agent.reports_to
    assert_bulk_audit manager, "update", :title
    assert_bulk_audit agent, "update", :title
  end

  test "rolls back manager changes if a selected employee would report to themselves" do
    first = Employee.create!(id: 1, first_name: "Taylor", last_name: "Reed", address: "1 Main St")
    agent = employees(:sales_agent)

    assert_no_difference("AuditEvent.count") do
      submit_bulk_edit bulk_actions_employees_bulk_edit_index_path, [first, agent], reports_to: agent.id
    end
    assert_response :unprocessable_entity
    assert_nil first.reload.reports_to
    assert_equal employees(:general_manager).id, agent.reload.reports_to
  end
end
