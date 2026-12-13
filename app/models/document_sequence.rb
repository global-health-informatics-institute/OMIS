# frozen_string_literal: true

# Stores the next business document number independently from database record IDs.
class DocumentSequence < ApplicationRecord
  validates :document_type, presence: true, uniqueness: true

  def self.next_number!(document_type:)
    # `create_or_find_by!` still runs the uniqueness validator before it can recover from
    # the database unique index. Once a sequence exists, that raises RecordInvalid instead
    # of returning the existing row. Find first so every later document uses the same counter.
    sequence = find_or_create_by!(document_type:) { |record| record.last_number = 0 }

    sequence.with_lock do
      sequence.increment!(:last_number)
      sequence.last_number
    end
  end
end
