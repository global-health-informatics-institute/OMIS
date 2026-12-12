# frozen_string_literal: true

require 'tmpdir'

class PurchaseRequestSendLpoDocumentsService # rubocop:disable Style/Documentation
  SENIOR_FINANCE_DESIGNATIONS = [
    'Director of Finance and Administration',
    'Finance & Administration Lead',
    'Finance Lead'
  ].freeze

  class << self
    def call(purchase_request, suppliers: nil)
      new(purchase_request, suppliers).call
    end
  end

  def initialize(purchase_request, suppliers)
    @purchase_request = purchase_request
    @suppliers = suppliers
  end

  def call # rubocop:disable Metrics/MethodLength
    raise ArgumentError, 'The Executive Director approver has no email address' if ed_email.blank?

    Dir.mktmpdir("lpo-#{purchase_request.requisition_id}-") do |directory|
      documents = lpo_suppliers.map do |supplier|
        generate_supplier_documents(directory, supplier)
      end

      PurchaseRequestMailer.lpo_documents(
        purchase_request,
        ed_email,
        senior_finance_emails,
        documents
      ).deliver_now
    end
  end

  private

  attr_reader :purchase_request

  def lpo_suppliers
    @lpo_suppliers ||= (@suppliers || purchase_request.lpo_suppliers).to_a.tap do |suppliers|
      raise ArgumentError, 'No selected supplier accepts an LPO' if suppliers.empty?
    end
  end

  def generate_supplier_documents(directory, supplier) # rubocop:disable Metrics/MethodLength
    signed_lpo_path = File.join(directory, "signed_lpo_supplier_#{supplier.id}.pdf")
    unsigned_lpo_path = File.join(directory, "unsigned_lpo_supplier_#{supplier.id}.pdf")
    document_number = PurchaseRequestDocumentNumberService.call(
      purchase_request:,
      document_type: 'local_purchase_order'
    )

    PurchaseRequestGenerateLpoFileService.generate_signed_lpo(
      purchase_request:,
      supplier:,
      document_number:,
      output_path: signed_lpo_path
    )
    PurchaseRequestGenerateLpoFileService.generate_unsigned_lpo(
      purchase_request:,
      supplier:,
      document_number:,
      output_path: unsigned_lpo_path
    )

    { supplier:, signed_lpo_path:, unsigned_lpo_path: }
  end

  def ed_email
    @ed_email ||= email_for(purchase_request.purchase_request_detail.lpo_ed_approver)
  end

  def senior_finance_emails
    Employee.joins(employee_designations: :designation)
            .includes(:person)
            .where(still_employed: true, employee_designations: { end_date: nil },
                   designations: { designated_role: SENIOR_FINANCE_DESIGNATIONS })
            .filter_map { |employee| email_for(employee) }
            .uniq
            .excluding(ed_email)
  end

  def email_for(employee)
    person = employee&.person
    person&.official_email.presence || person&.email_address
  end
end
