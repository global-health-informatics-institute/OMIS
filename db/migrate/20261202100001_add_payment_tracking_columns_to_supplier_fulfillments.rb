# frozen_string_literal: true

class AddPaymentTrackingColumnsToSupplierFulfillments < ActiveRecord::Migration[7.0] # rubocop:disable Style/Documentation
  def change
    add_column :supplier_fulfillments, :payment_request_prepared_by, :integer
    add_column :supplier_fulfillments, :payment_request_prepared_on, :datetime
    add_column :supplier_fulfillments, :payment_request_finance_approved_by, :integer
    add_column :supplier_fulfillments, :payment_request_finance_approved_on, :datetime
    add_column :supplier_fulfillments, :payment_request_ed_approved_by, :integer
    add_column :supplier_fulfillments, :payment_request_ed_approved_on, :datetime
    add_column :supplier_fulfillments, :completed_on, :datetime
    add_column :supplier_fulfillments, :terminated_on, :datetime
  end
end
