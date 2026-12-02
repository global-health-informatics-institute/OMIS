# frozen_string_literal: true

class CreateSupplierFulfillments < ActiveRecord::Migration[7.0] # rubocop:disable Style/Documentation
  def change # rubocop:disable Metrics/MethodLength
    create_table :supplier_fulfillments do |t|
      t.references :requisition,
                   type: :integer,
                   null: false,
                   foreign_key: { to_table: :requisitions, primary_key: :requisition_id }
      t.references :supplier, null: false, foreign_key: true
      t.string :status, null: false, default: 'pending_delivery_confirmation'
      t.datetime :delivered_on
      t.datetime :accepted_on
      t.datetime :payment_ready_on
      t.timestamps
    end

    add_index :supplier_fulfillments, %i[requisition_id supplier_id], unique: true
  end
end
