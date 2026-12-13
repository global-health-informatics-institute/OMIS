# frozen_string_literal: true

require 'base64'

class PurchaseRequestMailer < ApplicationMailer # rubocop:disable Style/Documentation
  def requester_state_update(
    purchase_request,
    requester,
    recipient_email,
    action_description,
    current_state: purchase_request.current_state,
    supplier_fulfillment_id: nil
  )
    @purchase_request = purchase_request
    @requester_name = requester&.person&.full_name || 'Requester'
    @current_state = current_state
    @action_description = action_description
    @submitted_on = purchase_request.initiated_on || purchase_request.created_at.to_date
    @view_url = "#{Rails.application.config.omis_url}/requisitions/purchase_requests/#{purchase_request.requisition_id}"
    @view_url += "?supplier_fulfillment_id=#{supplier_fulfillment_id}" if supplier_fulfillment_id.present?

    mail(
      to: recipient_email,
      subject: "Purchase Request Status Update: #{@current_state}"
    )
  end

  def review_required( # rubocop:disable Metrics/ParameterLists,Metrics/MethodLength,Metrics/AbcSize,Metrics/CyclomaticComplexity
    purchase_request,
    requester, actor,
    recipient_email,
    committee_meeting: nil,
    stand_in_for: nil,
    cc_emails: [],
    current_state: purchase_request.current_state,
    supplier_fulfillment_id: nil
  )
    @purchase_request = purchase_request
    @requester_name = requester&.person&.full_name || 'the requester'
    @actor_name = actor.person.full_name
    @current_state = current_state
    @committee_meeting = committee_meeting
    @stand_in_for_name = stand_in_for&.person&.full_name
    @submitted_on = purchase_request.initiated_on || purchase_request.created_at.to_date
    @actor_is_requester = requester&.employee_id == actor&.employee_id
    @review_url = "#{Rails.application.config.omis_url}/requisitions/purchase_requests/#{purchase_request.requisition_id}"
    @review_url += "?supplier_fulfillment_id=#{supplier_fulfillment_id}" if supplier_fulfillment_id.present?

    mail(
      to: recipient_email,
      cc: cc_emails,
      subject: 'Purchase Request Requires Your Action'
    )
  end

  def lpo_documents(purchase_request, recipient_email, cc_emails, documents) # rubocop:disable Metrics/AbcSize,Metrics/CyclomaticComplexity,Metrics/MethodLength
    @purchase_request = purchase_request
    @requester_name = purchase_request.initiator&.person&.full_name || 'the requester'
    @recipient_name = purchase_request.purchase_request_detail.lpo_ed_approver&.person&.full_name || 'Executive Director'

    documents.each do |document|
      supplier = document[:supplier]
      attachment_prefix = "lpo_#{purchase_request.requisition_id}_supplier_#{supplier.id}"
      attachments["signed_#{attachment_prefix}.pdf"] = File.binread(document[:signed_lpo_path])
      attachments["unsigned_#{attachment_prefix}.pdf"] = File.binread(document[:unsigned_lpo_path])
    end

    mail(
      to: recipient_email,
      cc: cc_emails,
      subject: "LPO documents: #{purchase_request.purpose}"
    )
  end

  def payment_voucher_documents( # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
    purchase_request,
    supplier_fulfillment,
    recipient_email,
    cc_emails,
    signed_payment_voucher_path,
    unsigned_payment_voucher_path
  )
    @purchase_request = purchase_request
    @supplier_fulfillment = supplier_fulfillment
    @requester_name = purchase_request.initiator&.person&.full_name || 'the requester'
    @recipient_name = supplier_fulfillment.payment_request_ed_approver&.person&.full_name || 'Executive Director'

    attachment_prefix = "payment_voucher_#{purchase_request.requisition_id}_supplier_#{supplier_fulfillment.supplier_id}"
    attachments["signed_#{attachment_prefix}.pdf"] =
      File.binread(signed_payment_voucher_path)
    attachments["unsigned_#{attachment_prefix}.pdf"] =
      File.binread(unsigned_payment_voucher_path)

    mail(
      to: recipient_email,
      cc: cc_emails,
      subject: "Payment voucher documents: #{purchase_request.purpose} — #{supplier_fulfillment.supplier.name}"
    )
  end

  def purchase_request_documents(purchase_request, cc_emails, signed_pdf:, unsigned_pdf:)
    @purchase_request = purchase_request
    @requester_name = purchase_request.initiator&.person&.full_name || 'the requester'

    attachment_prefix = "purchase_request_#{purchase_request.requisition_id}"
    attachments["signed_#{attachment_prefix}.pdf"] = Base64.strict_decode64(signed_pdf)
    attachments["unsigned_#{attachment_prefix}.pdf"] = Base64.strict_decode64(unsigned_pdf)

    mail(
      to: [],
      cc: cc_emails,
      subject: "Approved purchase request documents: #{purchase_request.purpose}"
    )
  end
end
