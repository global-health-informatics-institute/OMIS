# frozen_string_literal: true

# Stores the next business document number independently from database record IDs.
class DocumentSequence < ApplicationRecord
  validates :document_type, presence: true, uniqueness: true

  def self.next_number!(document_type:)
    sequence = create_or_find_by!(document_type:) { |record| record.last_number = 0 }

    sequence.with_lock do
      sequence.increment!(:last_number)
      sequence.last_number
    end
  end
end
