# frozen_string_literal: true

class PurchaseRequestSaveVendorDetailsService # rubocop:disable Style/Documentation
  class << self
    def call(id:, suppliers_params:)
      purchase_request = PurchaseRequest.find(id)
      suppliers = build_suppliers(purchase_request, suppliers_params)

      validate!(purchase_request, suppliers)

      ActiveRecord::Base.transaction do
        suppliers.each { |entry| entry[:supplier].save! }
        purchase_request.shortlisted_suppliers.where.not(id: suppliers.map { |entry| entry[:supplier].id }).destroy_all
        suppliers.each { |entry| save_withholding_tax!(entry[:supplier], entry[:withholding_tax_charge]) }

        transition = WorkflowStateTransition.find_by!(
          workflow_state_id: purchase_request.workflow_state_id,
          action: 'Save Vendor Details'
        )
        purchase_request.update!(workflow_state_id: transition.next_state)
      end

      purchase_request
    end

    private

    def build_suppliers(purchase_request, suppliers_params) # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
      suppliers_params.values.filter_map do |attributes|
        next if attributes.values.all?(&:blank?)

        email = attributes[:email].to_s.strip.downcase
        supplier = Supplier.unscoped.find_or_initialize_by(requisition_id: purchase_request.requisition_id, email:)
        supplier.assign_attributes(
          name: attributes[:name].to_s.strip,
          mobile_number: attributes[:mobile_number].to_s.strip,
          email:
        )
        {
          supplier:,
          withholding_tax_charge_id: attributes[:withholding_tax_charge_id],
          withholding_tax_charge: supplier_withholding_tax_charge(attributes[:withholding_tax_charge_id])
        }
      end
    end

    def validate!(purchase_request, suppliers)
      minimum = minimum_supplier_count(purchase_request)
      if suppliers.size < minimum
        purchase_request.errors.add(:base, "At least #{minimum} suppliers must be saved before price entry")
      end

      if single_quotation_shortlisting?(purchase_request) && suppliers.size > 1
        purchase_request.errors.add(:base, 'Only one supplier can be saved for a single quotation')
      end

      suppliers.each do |entry|
        supplier = entry[:supplier]
        next if supplier.valid?

        supplier.errors.full_messages.each { |message| purchase_request.errors.add(:base, "Supplier #{message}") }
      end

      suppliers.each do |entry|
        next if entry[:withholding_tax_charge_id].blank? || entry[:withholding_tax_charge]

        purchase_request.errors.add(:base, "Choose a valid withholding tax for #{entry[:supplier].name}")
      end

      raise ActiveRecord::RecordInvalid, purchase_request if purchase_request.errors.any?
    end

    def minimum_supplier_count(purchase_request)
      return 1 if single_quotation_shortlisting?(purchase_request)

      PurchaseRequest.multiple_quotations_required
    end

    def single_quotation_shortlisting?(purchase_request)
      purchase_request.current_state == 'Pending Vendor Shortlisting - Single Quotation'
    end

    def supplier_withholding_tax_charge(charge_id)
      Charge.where(applies_to_supplier: true).find_by(id: charge_id)
    end

    def save_withholding_tax!(supplier, charge)
      supplier.requisition_supplier_charges.delete_all
      supplier.requisition_supplier_charges.create!(charge:) if charge
    end
  end
end
