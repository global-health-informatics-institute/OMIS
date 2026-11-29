# frozen_string_literal: true

class AddSelectedToRequisitionItemQuotations < ActiveRecord::Migration[7.0] # rubocop:disable Style/Documentation
  def change
    add_column :requisition_item_quotations, :selected, :boolean, null: false, default: false
  end
end
