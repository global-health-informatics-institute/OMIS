# frozen_string_literal: true

require 'tmpdir'

class PurchaseRequestSendPaymentVoucherDocumentsService # rubocop:disable Style/Documentation
  SENIOR_FINANCE_DESIGNATIONS = [
    'Director of Finance and Administration',
    'Finance & Administration Lead',
    'Finance Lead'
  ].freeze

  class << self
    def call(supplier_fulfillment)
      new(supplier_fulfillment).call
    end
  end

  def initialize(supplier_fulfillment)
    @supplier_fulfillment = supplier_fulfillment
    @purchase_request = supplier_fulfillment.purchase_request
  end

  def call # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
    raise ArgumentError, 'The Executive Director approver has no email address' if ed_email.blank?

    Dir.mktmpdir("payment-voucher-#{purchase_request.requisition_id}-supplier-#{supplier_fulfillment.supplier_id}-") do |directory|
      signed_payment_voucher_path = File.join(directory, 'signed_payment_voucher.pdf')
      unsigned_payment_voucher_path = File.join(directory, 'unsigned_payment_voucher.pdf')
      document_number = PurchaseRequestDocumentNumberService.call(
        purchase_request:,
        document_type: 'payment_voucher'
      )

      PurchaseRequestGeneratePaymentVoucherFileService.generate_signed_payment_voucher(
        purchase_request:,
        supplier_fulfillment:,
        document_number:,
        output_path: signed_payment_voucher_path
      )
      PurchaseRequestGeneratePaymentVoucherFileService.generate_unsigned_payment_voucher(
        purchase_request:,
        supplier_fulfillment:,
        document_number:,
        output_path: unsigned_payment_voucher_path
      )

      PurchaseRequestMailer.payment_voucher_documents(
        purchase_request,
        supplier_fulfillment,
        ed_email,
        senior_finance_emails,
        signed_payment_voucher_path,
        unsigned_payment_voucher_path
      ).deliver_now
    end
  end

  private

  attr_reader :purchase_request, :supplier_fulfillment

  def ed_email
    @ed_email ||= email_for(supplier_fulfillment.payment_request_ed_approver)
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
