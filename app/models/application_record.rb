class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  def self.with_association_count_in_range(association_name, minimum, maximum, matching:)
    result = where(id: matching)
    return result if minimum.nil? && maximum.nil?
    return result unless (minimum.nil? || minimum <= 0) && (maximum.nil? || maximum >= 0)

    association = reflect_on_association(association_name)
    foreign_key = association.foreign_key
    children = association.klass.unscoped.where.not(foreign_key => nil)
    result.or(where.not(id: children.select(foreign_key)))
  end
end
