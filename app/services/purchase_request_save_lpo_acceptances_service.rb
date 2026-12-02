# frozen_string_literal: true

class PurchaseRequestSaveLpoAcceptancesService # rubocop:disable Style/Documentation
  class << self
    def call(id:, acceptances:, transition_action:)
      purchase_request = PurchaseRequest.find(id)
      suppliers = purchase_request.selected_suppliers.to_a

      ActiveRecord::Base.transaction do
        purchase_request.errors.add(:base, 'Select suppliers before recording LPO responses') if suppliers.empty?
        suppliers.each { |supplier| assign_acceptance(supplier, acceptances, purchase_request) }
        raise ActiveRecord::RecordInvalid, purchase_request if purchase_request.errors.any?

        suppliers.each(&:save!)
        PurchaseRequestSupplierFulfillmentService.create_for_direct_payment_suppliers!(purchase_request)
        action = suppliers.none?(&:accepts_lpo?) ? 'Forward to Payment Request' : transition_action
        transition_purchase_request!(purchase_request, action)
      end

      purchase_request
    end

    private

    def assign_acceptance(supplier, acceptances, purchase_request)
      value = acceptances[supplier.id.to_s]
      unless %w[true false].include?(value)
        purchase_request.errors.add(:base, "Record whether #{supplier.name} accepts an LPO")
        return
      end

      supplier.accepts_lpo = ActiveModel::Type::Boolean.new.cast(value)
    end

    def transition_purchase_request!(purchase_request, action)
      transition = WorkflowStateTransition.find_by!(
        workflow_state_id: purchase_request.workflow_state_id,
        action:
      )
      purchase_request.update!(workflow_state_id: transition.next_state)
    end
  end
end
