class Customer < ApplicationRecord
  belongs_to :support_rep, class_name: 'Employee', foreign_key: 'support_rep_id'
end
