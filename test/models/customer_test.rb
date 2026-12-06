require "test_helper"

class CustomerTest < ActiveSupport::TestCase
  test "customer name, address and support representative are required" do
    customer = Customer.new
    assert_not customer.valid?

    %i[first_name last_name address support_rep].each do |field|
      assert customer.errors[field].present?, "#{field} should have a validation error"
    end
  end

  test "the customer label and support representative come from the catalog record" do
    customer = customers(:john_doe)

    assert_equal "John Doe", customer.full_name
    assert_equal "John Doe", customer.to_s
    assert_equal employees(:sales_agent), customer.support_rep
  end

  test "invoice counts use the live association or a precomputed value of zero" do
    customer = customers(:john_doe)
    assert_equal 1, customer.display_invoices_count

    customer.invoices_count = 0
    assert_equal 0, customer.display_invoices_count
  end
end
