# frozen_string_literal: true

class CreateDocumentSequences < ActiveRecord::Migration[7.0] # rubocop:disable Style/Documentation
  def change
    create_table :document_sequences do |t|
      t.string :document_type, null: false
      t.integer :last_number, null: false, default: 0

      t.timestamps
    end

    add_index :document_sequences, :document_type, unique: true
  end
end
