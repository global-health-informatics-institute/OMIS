# frozen_string_literal: true

class AddVendorSelectionReasonToPurchaseRequestDetails < ActiveRecord::Migration[7.0] # rubocop:disable Style/Documentation
  def change
    add_column :purchase_request_details, :vendor_selection_reason, :text
  end
end
