# frozen_string_literal: true

class AddAcceptsLpoToSuppliers < ActiveRecord::Migration[7.0] # rubocop:disable Style/Documentation
  def change
    add_column :suppliers, :accepts_lpo, :boolean
  end
end
