# app/services/purchase_request_service.rb
# frozen_string_literal: true

class PurchaseRequestShowService # rubocop:disable Style/Documentation
  class << self
    def show(id)
      # 1. Guard against the controller passing a Requisition object
      if id.is_a?(ActiveRecord::Base)
        raise ArgumentError,
              "PurchaseRequestShowService expects a params Hash, but received a #{id.class.name}. Please pass `params` from the controller." # rubocop:disable Layout/LineLength
      end

      purchase_request = build_requisition_attributes(id)
      PurchaseRequestSupplierFulfillmentService.ensure_split_tracks!(purchase_request)
      purchase_request
    end

    private

    def build_requisition_attributes(requisition_id)
      # a complete purchase request requisition object with all its associated data
      PurchaseRequest.includes(
        { requisition_items: :requisition_budget_line },
        :requisition_donor,
        :initiator,
        :approver,
        { purchase_request_detail: :department }
      ).find(requisition_id)
    end
  end
end
