# frozen_string_literal: true

class PurchaseRequestDeclineLpoService # rubocop:disable Style/Documentation
  class << self
    def decline_lpo_request(id, supplier_id: nil)
      purchase_request = PurchaseRequest.find(id)
      suppliers = purchase_request.lpo_suppliers.to_a

      return transition_purchase_request(purchase_request, 'Decline LPO Request') if purchase_request.shortlisted_suppliers.one?

      decline_supplier_lpo!(purchase_request, supplier_id)
      purchase_request
    end

    private

    def transition_purchase_request(purchase_request, action)
      transition = WorkflowStateTransition.find_by!(
        workflow_state_id: purchase_request.workflow_state_id,
        action: action
      )

      ActiveRecord::Base.transaction do
        purchase_request.update!(workflow_state_id: transition.next_state)
      end

      purchase_request
    end

    def decline_supplier_lpo!(purchase_request, supplier_id)
      supplier = purchase_request.lpo_suppliers.find_by(id: supplier_id)
      unless supplier
        purchase_request.errors.add(:base, 'Choose a supplier whose LPO request should be declined')
        raise ActiveRecord::RecordInvalid, purchase_request
      end

      ActiveRecord::Base.transaction do
        supplier.update!(accepts_lpo: false)
        purchase_request.supplier_fulfillments.find_or_initialize_by(supplier:).update!(status: 'delivery_failed')
      end
    end
  end
end
