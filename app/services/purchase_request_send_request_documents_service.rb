# frozen_string_literal: true

require 'base64'
require 'tmpdir'

# Generates and queues the approved purchase request documents for finance and the requester.
class PurchaseRequestSendRequestDocumentsService
  class << self
    def call(purchase_request)
      new(purchase_request).call
    end
  end

  def initialize(purchase_request)
    @purchase_request = purchase_request
  end

  def call # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
    return if cc_emails.empty?

    Dir.mktmpdir("purchase-request-#{purchase_request.requisition_id}-") do |directory|
      signed_path = File.join(directory, 'signed_purchase_request.pdf')
      unsigned_path = File.join(directory, 'unsigned_purchase_request.pdf')
      document_number = PurchaseRequestDocumentNumberService.call(
        purchase_request:,
        document_type: 'purchase_request'
      )

      PurchaseRequestGenerateRequestFileService.generate_signed_purchase_request(
        purchase_request:,
        document_number:,
        output_path: signed_path
      )
      PurchaseRequestGenerateRequestFileService.generate_unsigned_purchase_request(
        purchase_request:,
        document_number:,
        output_path: unsigned_path
      )

      PurchaseRequestMailer.purchase_request_documents(
        purchase_request,
        cc_emails,
        signed_pdf: Base64.strict_encode64(File.binread(signed_path)),
        unsigned_pdf: Base64.strict_encode64(File.binread(unsigned_path))
      ).deliver_later
    end
  end

  private

  attr_reader :purchase_request

  def cc_emails
    @cc_emails ||= (finance_team_emails + [email_for(purchase_request.initiator)]).compact.uniq
  end

  def finance_team_emails
    designation_ids = WorkflowStateActor.where(workflow_state_id: purchase_request.workflow_state_id)
                                         .pluck(:employee_designation_id)
    return [] if designation_ids.empty?

    Employee.joins(:employee_designations)
            .includes(:person)
            .where(employee_designations: { designation_id: designation_ids, end_date: nil })
            .distinct
            .filter_map { |employee| email_for(employee) }
  end

  def email_for(employee)
    person = employee&.person
    person&.official_email.presence || person&.email_address
  end
end
