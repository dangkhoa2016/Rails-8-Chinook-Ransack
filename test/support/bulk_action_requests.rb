require "test_helper"

class BulkActionRequestTest < ActionDispatch::IntegrationTest
  setup { sign_in_admin }

  private

  def submit_bulk_edit(path, records, **changes)
    resource = records.first.class.model_name.param_key
    post path, params: { picked_ids: records.map(&:id).join(","), resource => changes }
  end

  def submit_bulk_delete(path, *records)
    post path, params: { picked_ids: records.map(&:id).join(",") }
  end

  def assert_bulk_deleted(path, *records)
    model = records.first.class
    assert_difference({ -> { model.count } => -records.size, "AuditEvent.count" => records.size }) do
      submit_bulk_delete(path, *records)
    end
    assert_response :success

    records.each do |record|
      assert_not model.exists?(record.id)
      assert_bulk_audit(record, "destroy")
    end
  end

  def assert_bulk_audit(record, action, *changed_fields)
    event = AuditEvent.where(resource_type: record.class.name, resource_id: record.id, action: action).sole

    assert_equal users(:admin_user).id, event.user_id
    assert_equal changed_fields.map(&:to_s).sort, event.changed_fields.sort
  end
end
