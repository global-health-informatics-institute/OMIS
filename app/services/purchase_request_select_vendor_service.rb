# frozen_string_literal: true

class PurchaseRequestSelectVendorService # rubocop:disable Style/Documentation
  class << self
    def call(id:, selected_supplier_ids:, selection_reason:) # rubocop:disable Metrics/MethodLength
      purchase_request = PurchaseRequest.find(id)

      ActiveRecord::Base.transaction do
        RequisitionItemQuotation.where(
          requisition_item_id: purchase_request.requisition_items.select(:requisition_item_id)
        ).selected.update_all(selected: false) # rubocop:disable Rails/SkipsModelValidations,Lint/RedundantCopDisableDirective
        select_suppliers!(purchase_request, selected_supplier_ids)
        save_selection_reason!(purchase_request, selection_reason)
        raise ActiveRecord::RecordInvalid, purchase_request if purchase_request.errors.any?

        transition = WorkflowStateTransition.find_by!(
          workflow_state_id: purchase_request.workflow_state_id,
          action: 'Select Vendor'
        )
        purchase_request.update!(workflow_state_id: transition.next_state)
      end

      purchase_request
    end

    private

    def select_suppliers!(purchase_request, selected_supplier_ids)
      purchase_request.requisition_items.each do |item|
        supplier_id = selected_supplier_ids[item.requisition_item_id.to_s]
        quotation = item.requisition_item_quotations.find_by(supplier_id:)

        if quotation
          quotation.update!(selected: true)
        else
          purchase_request.errors.add(:base, "Select an available supplier for #{item.item_name}")
        end
      end
    end

    def save_selection_reason!(purchase_request, selection_reason)
      reason = selection_reason.to_s.strip
      if reason.blank?
        purchase_request.errors.add(:base, 'Vendor selection reason is required')
        return
      end

      purchase_request.purchase_request_detail.update!(vendor_selection_reason: reason)
    end
  end
end
