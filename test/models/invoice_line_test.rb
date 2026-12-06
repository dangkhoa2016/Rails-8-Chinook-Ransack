require "test_helper"

class InvoiceLineTest < ActiveSupport::TestCase
  test "a line requires the invoice, track, quantity and unit price" do
    line = InvoiceLine.new
    assert_not line.valid?

    %i[invoice track quantity unit_price].each do |field|
      assert line.errors[field].present?, "#{field} should have a validation error"
    end
  end

  test "the line total multiplies the decimal unit price by quantity" do
    line = invoice_lines(:line_one)
    line.update!(unit_price: "0.29", quantity: 3)

    assert_equal BigDecimal("0.87"), line.reload.total_price
    assert_equal customers(:john_doe), line.customer
    assert_equal tracks(:enter_sandman), line.track
  end
end
