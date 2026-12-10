# frozen_string_literal: true

# Formats business document numbers as NN<Project Short Name><MM><YY>, for example 05GHII1226.
class PurchaseRequestDocumentNumberService # rubocop:disable Style/Documentation
  class << self
    def call(purchase_request:, document_type:, issued_on: Time.current)
      number = DocumentSequence.next_number!(document_type:)
      project_short_name = purchase_request.project&.short_name.to_s.strip
      raise ArgumentError, 'A project short name is required to generate a document number' if project_short_name.blank?

      format('%02d%s%s', number, project_short_name.upcase, issued_on.strftime('%m%y'))
    end
  end
end
