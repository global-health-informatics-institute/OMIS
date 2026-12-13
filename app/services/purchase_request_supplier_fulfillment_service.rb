# frozen_string_literal: true

# Creates and advances the permanent per-supplier fulfillment tracks.
class PurchaseRequestSupplierFulfillmentService # rubocop:disable Style/Documentation
  SPLIT_PARENT_STATES = [
    'Pending LPO Request Submission',
    'Pending LPO Review - Finance Team',
    'Pending LPO Review - ED',
    'Pending Delivery Confirmation'
  ].freeze

  class << self
    def create_for_selected_suppliers!(purchase_request)
      purchase_request.selected_suppliers.find_each do |supplier|
        create_fulfillment!(purchase_request, supplier, initial_status_for(supplier))
      end
    end

    # Supports requests that passed LPO Check before supplier fulfillments were introduced.
    def ensure_split_tracks!(purchase_request)
      lpo_status = lpo_status_for_parent_state(purchase_request.current_state)
      return unless lpo_status

      purchase_request.selected_suppliers.find_each do |supplier|
        status = supplier.accepts_lpo? ? lpo_status : 'pending_payment_request'
        create_fulfillment!(purchase_request, supplier, status)
      end
    end

    def prepare_lpo_request(purchase_request_id:, fulfillment_id:, prepared_by:)
      fulfillment = find_fulfillment!(purchase_request_id, fulfillment_id)
      advance!(fulfillment, 'pending_lpo_request_submission', status: 'pending_lpo_review_finance')
      fulfillment.purchase_request.purchase_request_detail.update!(
        lpo_prepared_by: prepared_by,
        lpo_prepared_on: Time.current
      )
      fulfillment
    end

    def approve_lpo_request(purchase_request_id:, fulfillment_id:, approved_by:)
      fulfillment = find_fulfillment!(purchase_request_id, fulfillment_id)

      case fulfillment.status
      when 'pending_lpo_review_finance'
        advance!(fulfillment, fulfillment.status, status: 'pending_lpo_review_ed')
        fulfillment.purchase_request.purchase_request_detail.update!(
          lpo_finance_approved_by: approved_by,
          lpo_finance_approved_on: Time.current
        )
        fulfillment
      when 'pending_lpo_review_ed'
        advance!(fulfillment, fulfillment.status, status: 'pending_delivery_confirmation')
        fulfillment.purchase_request.purchase_request_detail.update!(
          lpo_ed_approved_by: approved_by,
          lpo_ed_approved_on: Time.current
        )
        PurchaseRequestSendLpoDocumentsService.call(fulfillment.purchase_request, suppliers: [fulfillment.supplier])
        fulfillment
      else
        invalid_transition!(fulfillment, 'approve the LPO request')
      end
    end

    def decline_lpo_request(purchase_request_id:, fulfillment_id:)
      fulfillment = find_fulfillment!(purchase_request_id, fulfillment_id)
      unless %w[pending_lpo_review_finance pending_lpo_review_ed].include?(fulfillment.status)
        invalid_transition!(fulfillment, 'decline the LPO request')
      end

      fulfillment.update!(status: 'lpo_declined')
      fulfillment
    end

    def confirm_delivery(purchase_request_id:, fulfillment_id:)
      fulfillment = find_fulfillment!(purchase_request_id, fulfillment_id)
      fulfillment.update!(status: 'pending_item_acceptance', delivered_on: Time.current)
      fulfillment
    end

    def accept_item(purchase_request_id:, fulfillment_id:)
      fulfillment = find_fulfillment!(purchase_request_id, fulfillment_id)
      fulfillment.update!(status: 'pending_payment_request', accepted_on: Time.current, payment_ready_on: Time.current)
      fulfillment
    end

    def decline_item(purchase_request_id:, fulfillment_id:)
      fulfillment = find_fulfillment!(purchase_request_id, fulfillment_id)
      fulfillment.update!(status: 'pending_delivery_confirmation', delivered_on: nil, accepted_on: nil, payment_ready_on: nil)
      fulfillment
    end

    def source_replacement_quote(purchase_request_id:, fulfillment_id:)
      purchase_request = PurchaseRequest.find(purchase_request_id)
      fulfillment = find_fulfillment!(purchase_request_id, fulfillment_id)

      unless single_supplier_replacement?(purchase_request, fulfillment)
        purchase_request.errors.add(:base, 'A replacement quote can only be sourced for the active single supplier')
        raise ActiveRecord::RecordInvalid, purchase_request
      end

      invalid_transition!(fulfillment, 'source a replacement quote') unless fulfillment.pending_delivery_confirmation?

      transition = WorkflowStateTransition.find_by!(
        workflow_state_id: purchase_request.workflow_state_id,
        action: 'Choose Other Vendor'
      )

      ActiveRecord::Base.transaction do
        fulfillment.update!(status: 'delivery_failed')
        fulfillment.supplier.update!(voided: true)
        fulfillment.supplier.requisition_item_quotations.update_all(selected: false) # rubocop:disable Rails/SkipsModelValidations
        purchase_request.update!(workflow_state_id: transition.next_state)
      end

      purchase_request
    end

    def mark_quote_as_failed(purchase_request_id:, fulfillment_id:)
      purchase_request = PurchaseRequest.find(purchase_request_id)
      fulfillment = find_fulfillment!(purchase_request_id, fulfillment_id)

      unless single_supplier_replacement?(purchase_request, fulfillment)
        purchase_request.errors.add(:base, 'The quotation can only be marked as failed for the active single supplier')
        raise ActiveRecord::RecordInvalid, purchase_request
      end

      invalid_transition!(fulfillment, 'mark the quotation as failed') unless fulfillment.pending_delivery_confirmation?

      transition = WorkflowStateTransition.find_by!(
        workflow_state_id: purchase_request.workflow_state_id,
        action: 'Mark Delivery as Failed'
      )

      ActiveRecord::Base.transaction do
        fulfillment.update!(status: 'delivery_failed')
        purchase_request.update!(workflow_state_id: transition.next_state)
      end

      purchase_request
    end

    def prepare_payment_request(purchase_request_id:, fulfillment_id:, prepared_by:)
      fulfillment = find_fulfillment!(purchase_request_id, fulfillment_id)
      advance!(fulfillment, 'pending_payment_request',
               status: 'pending_payment_request_review_finance',
               payment_request_prepared_by: prepared_by,
               payment_request_prepared_on: Time.current)
    end

    def approve_payment_request(purchase_request_id:, fulfillment_id:, approved_by:)
      fulfillment = find_fulfillment!(purchase_request_id, fulfillment_id)

      case fulfillment.status
      when 'pending_payment_request_review_finance'
        advance!(fulfillment, fulfillment.status,
                 status: 'pending_payment_request_review_ed',
                 payment_request_finance_approved_by: approved_by,
                 payment_request_finance_approved_on: Time.current)
      when 'pending_payment_request_review_ed'
        advance!(fulfillment, fulfillment.status,
                 status: 'completed',
                 payment_request_ed_approved_by: approved_by,
                 payment_request_ed_approved_on: Time.current,
                 completed_on: Time.current)
        PurchaseRequestSendPaymentVoucherDocumentsService.call(fulfillment)
        fulfillment
      else
        invalid_transition!(fulfillment, 'approve payment request')
      end
    end

    def terminate_payment_request(purchase_request_id:, fulfillment_id:)
      fulfillment = find_fulfillment!(purchase_request_id, fulfillment_id)
      unless SupplierFulfillment::PAYMENT_WORKFLOW_STATES.key?(fulfillment.status)
        invalid_transition!(fulfillment, 'terminate payment request')
      end

      fulfillment.update!(status: 'payment_terminated', terminated_on: Time.current)
      fulfillment
    end

    private

    def create_fulfillment!(purchase_request, supplier, status)
      fulfillment = purchase_request.supplier_fulfillments.find_or_initialize_by(supplier:)
      return fulfillment if fulfillment.persisted?

      fulfillment.status = status
      fulfillment.payment_ready_on = Time.current if status == 'pending_payment_request'
      fulfillment.save!
      fulfillment
    end

    def initial_status_for(supplier)
      supplier.accepts_lpo? ? 'pending_lpo_request_submission' : 'pending_payment_request'
    end

    def lpo_status_for_parent_state(state)
      {
        SPLIT_PARENT_STATES[0] => 'pending_lpo_request_submission',
        SPLIT_PARENT_STATES[1] => 'pending_lpo_review_finance',
        SPLIT_PARENT_STATES[2] => 'pending_lpo_review_ed',
        SPLIT_PARENT_STATES[3] => 'pending_delivery_confirmation'
      }[state]
    end

    def single_supplier_replacement?(purchase_request, fulfillment)
      purchase_request.current_state == 'Pending Delivery Confirmation' &&
        purchase_request.shortlisted_suppliers.one? &&
        purchase_request.shortlisted_suppliers.exists?(id: fulfillment.supplier_id)
    end

    def advance!(fulfillment, expected_status, attributes)
      if fulfillment.status == expected_status
        fulfillment.update!(attributes)
        return fulfillment
      end

      invalid_transition!(fulfillment, attributes[:status].humanize)
    end

    public

    def ensure_parent_workflow_available!(purchase_request)
      return unless purchase_request.supplier_fulfillments.exists?

      purchase_request.errors.add(:base, 'Supplier fulfillment has started; use the supplier-specific actions')
      raise ActiveRecord::RecordInvalid, purchase_request
    end

    private

    def invalid_transition!(fulfillment, action)
      fulfillment.errors.add(:status, "cannot #{action} while #{fulfillment.status.humanize}")
      raise ActiveRecord::RecordInvalid, fulfillment
    end

    def find_fulfillment!(purchase_request_id, fulfillment_id)
      SupplierFulfillment.find_by!(id: fulfillment_id, requisition_id: purchase_request_id)
    end
  end
end
