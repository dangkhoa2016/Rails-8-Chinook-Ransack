require "test_helper"

class EmployeeTest < ActiveSupport::TestCase
  test "an employee needs a name and address but can have no manager" do
    employee = Employee.new
    assert_not employee.valid?

    %i[first_name last_name address].each do |field|
      assert employee.errors.of_kind?(field, :blank)
    end
    assert employees(:general_manager).valid?
    assert_nil employees(:general_manager).reporting_to
  end

  test "a new employee cannot be their own manager before an ID is assigned" do
    employee = Employee.new(first_name: "Taylor", last_name: "Reed", address: "1 Main St")
    employee.reporting_to = employee

    assert_not employee.valid?
    assert employee.errors[:reports_to].present?
  end

  test "customer and subordinate counts can use precomputed zeros" do
    manager = employees(:general_manager)
    agent = employees(:sales_agent)

    assert_equal "Jane Peacock", agent.to_s
    assert_equal 1, manager.display_subordinates_count
    assert_equal 2, agent.display_customers_count

    manager.subordinates_count = 0
    agent.customers_count = 0
    assert_equal 0, manager.display_subordinates_count
    assert_equal 0, agent.display_customers_count
  end
end
