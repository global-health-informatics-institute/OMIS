# frozen_string_literal: true

class PurchaseRequestChooseOtherVendorService # rubocop:disable Style/Documentation
  class << self
    def choose_other_vendor(id)
      transition_purchase_request(id, 'Choose Other Vendor')
    end

    private

    def transition_purchase_request(id, action)
      purchase_request = PurchaseRequest.find(id)
      if purchase_request.supplier_fulfillments.exists?
        purchase_request.errors.add(:base, 'Suppliers cannot be changed after fulfillment has started')
        raise ActiveRecord::RecordInvalid, purchase_request
      end

      transition = WorkflowStateTransition.find_by!(
        workflow_state_id: purchase_request.workflow_state_id,
        action: action
      )

      purchase_request.update!(workflow_state_id: transition.next_state)
      purchase_request
    end
  end
end
