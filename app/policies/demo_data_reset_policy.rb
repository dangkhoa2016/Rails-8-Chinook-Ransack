class DemoDataResetPolicy < ApplicationPolicy
  def reset? = DemoDataReset.enabled? && user.has_permission?("demo_data.reset")
end
