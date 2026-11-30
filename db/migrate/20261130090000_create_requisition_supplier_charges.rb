# frozen_string_literal: true

class CreateRequisitionSupplierCharges < ActiveRecord::Migration[7.0] # rubocop:disable Style/Documentation
  def change
    create_table :requisition_supplier_charges do |t|
      t.references :supplier, null: false, foreign_key: true
      t.references :charge, null: false, foreign_key: true
      t.decimal :charge_value, precision: 12, scale: 4, null: false
      t.timestamps
    end

    add_index :requisition_supplier_charges, %i[supplier_id charge_id], unique: true
  end
end
