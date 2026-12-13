# frozen_string_literal: true

# app/helpers/requisitions/purchase_requests_helper.rb
module Requisitions
  module PurchaseRequestsHelper # rubocop:disable Style/Documentation,Metrics/ModuleLength
    REQUEST_DETAIL_STATES = [
      'Pending Supervisor Review',
      'Purchase Request Declined',
      'Purchase Request Recalled',
      'Pending Item Acceptance',
      'Purchase Request Complete',
      'Pending Sourcing Quotation'
    ].freeze

    APPROVAL_STATES = [
      'Pending Supervisor Review',
      'Pending Sourcing Quotation',
      'Purchase Request Declined',
      'Purchase Request Recalled',
      'Purchase Request Complete'
    ].freeze

    ITEM_DETAIL_STATES = (REQUEST_DETAIL_STATES + [
      'Pending Vendor Shortlisting - Single Quotation',
      'Pending Sourcing Quotation',
      'Pending Vendor Analysis - Single Quotation',
      'Pending Vendor Shortlisting - IPC',
      'Pending Vendor Shortlisting - Multiple Quotation',
      'Pending LPO Check',
      'Pending Payment Request',
      'Payment Request',
      'Pending LPO Request Submission',
      'Pending LPO Review - Finance Team',
      'Pending LPO Review - ED',
      'Pending Delivery Confirmation',
      'Pending Item Acceptance',
      'Item Delivery Failed',
      'Pending Payment Request Review - Finance Team',
      'Pending Payment Request Review (Payment Voucher) - ED'
    ]).freeze

    SOURCING_QOUTATION_STATES = [
      'Pending Vendor Analysis - Single Quotation',
      'Item Delivery Failed',
      # 'Pending Payment Request',
      'Pending Payment Request Review - Finance Team',
      'Pending Payment Request Review (Payment Voucher) - ED',
      'Purchase Request Complete',
      'Pending Item Acceptance'
    ].freeze

    SUPPLIER_SHORTLISTING_STATES = [
      'Pending Vendor Shortlisting - Single Quotation',
      'Pending Vendor Shortlisting - IPC',
      'Pending Vendor Shortlisting - Multiple Quotation'
    ].freeze

    SUPPLIER_PREVIEW_STATES = [
      'Pending Price Entry - IPC',
      'Pending Vendor Selection - IPC',
      'Pending Price Entry - Multiple Quotation',
      'Pending Vendor Selection - Multiple Quotation'
    ].freeze

    SUPPLIER_PRICE_ENTRY_STATES = [
      'Pending Price Entry - IPC',
      'Pending Price Entry - Multiple Quotation'
    ].freeze

    SUPPLIER_SELECTION_EDITABLE_STATES = [
      'Pending Vendor Selection - IPC',
      'Pending Vendor Selection - Multiple Quotation'
    ].freeze

    SUPPLIER_SELECTION_STATES = (
      SUPPLIER_SELECTION_EDITABLE_STATES + [
        'Pending LPO Check',
        'Pending LPO Request Submission',
        'Pending LPO Review - Finance Team',
        'Pending LPO Review - ED'
      ]
    ).freeze

    LPO_SUPPLIER_PREVIEW_STATES = [
      'Pending LPO Check',
      'Pending LPO Request Submission',
      'Pending LPO Review - Finance Team',
      'Pending LPO Review - ED'
    ].freeze

    SUPPLIER_FULFILLMENT_STATES = [
      'Pending Delivery Confirmation',
      'Pending Item Acceptance'
    ].freeze

    TAX_RATE_STATES = [
      'Pending IPC - Vendor Analysis',
      'Pending Vendor Analysis',
      'Pending LPO Request Submission',
      'Pending LPO Review - Finance Team',
      'Pending LPO Review - ED',
      'Pending Delivery Confirmation',
      'Pending Item Acceptance',
      'Pending Payment Request',
      'Pending Payment Request Review - Finance Team',
      'Pending Payment Request Review (Payment Voucher) - ED',
      'Purchase Request Complete'
    ].freeze

    VENDOR_ANALYSIS_CHARGE_NAMES = %w[
      levy.rate
      vat.rate
      dmvic.fee
      stamp.duty.fee
    ].freeze

    SUPPLIER_FULFILLMENT_WORKFLOW_STATES = {
      'pending_lpo_request_submission' => 'Pending LPO Request Submission',
      'pending_lpo_review_finance' => 'Pending LPO Review - Finance Team',
      'pending_lpo_review_ed' => 'Pending LPO Review - ED',
      'pending_delivery_confirmation' => 'Pending Delivery Confirmation',
      'pending_item_acceptance' => 'Pending Item Acceptance',
      'pending_payment_request' => 'Pending Payment Request',
      'pending_payment_request_review_finance' => 'Pending Payment Request Review - Finance Team',
      'pending_payment_request_review_ed' => 'Pending Payment Request Review (Payment Voucher) - ED',
      'completed' => 'Purchase Request Complete'
    }.freeze

    SUPPLIER_FULFILLMENT_STATUS_LABELS = {
      'pending_lpo_request_submission' => 'Pending LPO Request Submission',
      'pending_lpo_review_finance' => 'Pending LPO Review - Finance Team',
      'pending_lpo_review_ed' => 'Pending LPO Review - ED',
      'pending_delivery_confirmation' => 'Pending Delivery Confirmation',
      'pending_item_acceptance' => 'Pending Item Acceptance',
      'pending_payment_request' => 'Pending Payment Request',
      'pending_payment_request_review_finance' => 'Pending Payment Request Review - Finance Team',
      'pending_payment_request_review_ed' => 'Pending Payment Request Review - ED'
    }.freeze

    WORKFLOW_ACTION_DESCRIPTIONS = {
      'Approve Purchase Request' => 'Approves the purchase request and sends it to Finance and Administration for sourcing.',
      'Decline Purchase Request' => 'Declines the purchase request and closes it without further processing.',
      'Rescind Purchase Request' => 'Permanently closes the purchase request so that it cannot be submitted again.',
      'Recall Purchase Request' => 'Reopens the purchase request so it can be edited and resubmitted for review.',
      'Resubmit Purchase Request' => 'Submits the recalled purchase request again for supervisor review.',
      'Require Single Quotation' => 'Starts single-supplier sourcing and asks Finance to shortlist one supplier.',
      'Require Multiple Quotations' => 'Starts multiple-supplier sourcing and asks Finance to shortlist the required suppliers.',
      'Require IPC Review' => 'Sends the request to the Internal Procurement Committee for supplier sourcing and review.',
      'Mark Sourcing as Failed' => 'Closes the request because a suitable supplier or quotation could not be obtained.',
      'Save Vendor Details' => 'Saves the shortlisted supplier details and proceeds to quotation analysis.',
      'Save Qoutation' => 'Saves the supplier quotation and proceeds to the next sourcing decision.',
      'Select Vendor' => 'Confirms the selected supplier for each item and proceeds to the LPO check.',
      'Route to LPO Request' => 'Records the LPO decision and begins LPO preparation for suppliers who accept an LPO.',
      'Forward to Payment Request' => 'Skips LPO preparation and makes the request ready for payment preparation.',
      'Prepare LPO Request' => 'Prepares the LPO request and sends it for finance review.',
      'Approve LPO Request' => 'Approves the LPO request and sends it to the next LPO approval stage.',
      'Decline LPO Request' => 'Declines the LPO request and stops LPO processing for the selected supplier.',
      'Confirm Delivery' => 'Records that the supplier has delivered the items and asks the requester to confirm acceptance.',
      'Choose Other Vendor' => 'Returns the request to supplier selection so another vendor can be chosen.',
      'Mark Delivery as Failed' => 'Records that delivery was unsuccessful and closes this sourcing attempt.',
      'Accept Item' => 'Confirms that the delivered item was accepted and makes it ready for payment preparation.',
      'Decline Item' => 'Returns the item to delivery confirmation because it was not accepted.',
      'Prepare Payment Request' => 'Prepares the payment request and sends it for finance review.',
      'Approve Payment Request' => 'Approves the payment request and sends it to the next payment approval stage.',
      'Terminate Payment Request' => 'Closes the payment request without completing payment.'
    }.freeze

    def purchase_request_state_badge_class(state) # rubocop:disable Metrics/MethodLength
      case state.to_s.downcase
      when 'requested', 'pending approval', 'pending supervisor approval'
        'bg-secondary text-white'
      when 'approved', 'purchase request complete'
        'bg-success text-white'
      when 'purchase request rescinded', 'purchase request declined', 'voided', 'item delivery failed'
        'bg-danger text-white'
      when 'purchase request recalled', 'draft', 'pending submission', 'pending delivery confirmation'
        'bg-warning text-dark'
      when 'under review', 'pending review', 'pending supervisor review',
        'pending sourcing quotation', 'pending vendor analysis - single quotation',
        'pending vendor shortlisting - ipc', 'pending price entry - ipc', 'pending vendor selection - ipc',
        'pending vendor shortlisting - multiple quotation', 'pending price entry - multiple quotation',
        'pending vendor selection - multiple quotation', 'pending lpo check', 'pending lpo request submission',
        'pending lpo review - finance team', 'pending lpo review - ed',
        'pending item acceptance', 'pending payment request', 'pending payment request review - finance team',
        'pending payment request review (payment voucher) - ed', 'pending payment request review - ed',
        'pending payment request review (payment voucher) - finance team'
        'bg-primary-subtle text-primary-emphasis border-primary-subtle'
      else
        'bg-primary-subtle text-primary-emphasis border-primary-subtle'
      end
    end

    def available_actions_badge_class(action) # rubocop:disable Metrics/MethodLength
      case action.to_s.downcase
      # actions when state "Pending Supervisor Review"
      when 'approve purchase request', 'confirm delivery', 'approve lpo request', 'accept item',
        'approve payment request', 'route to lpo request'
        'bg-success text-white'
      when 'recall purchase request', 'choose other vendor', 'require ipc review'
        'bg-warning text-dark'
      when 'rescind purchase request', 'decline purchase request', 'mark sourcing as failed', 'mark delivery as failed',
        'decline item', 'terminate payment request', 'decline lpo request'
        'bg-danger text-white'
      when 'resubmit purchase request',
        'route to lpo', 'save qoutation', 'save vendor details', 'select vendor',
        'require single quotation', 'require multiple quotations', 'prepare lpo request', 'prepare payment request'
        'bg-primary text-white'
      else
        'bg-secondary text-white'
      end
    end

    def purchase_request_action_label(action)
      {
        'Require IPC Review' => 'Request IPC',
        'Require Single Quotation' => 'Single Quotation',
        'Require Multiple Quotations' => 'Multiple Quotations',
        'Select Vendor' => 'Save Vendor Selection',
        'Route to LPO Request' => 'Complete LPO Check',
        'Terminate Payment Request' => 'Decline Payment Request'
      }.fetch(action, action)
    end

    def field_edit_options(purchase_request, user)
      editable = purchase_request.editable_by?(user)

      {
        readonly: !editable,
        disabled: !editable
      }
    end

    def supplier_selection_edit_options(purchase_request, user)
      editable = purchase_request.current_state.in?(SUPPLIER_SELECTION_EDITABLE_STATES) &&
                 purchase_request.actor?(user)

      {
        disabled: !editable
      }
    end

    def purchase_request_departments
      Department.order(:department_name).pluck(:department_name, :department_id)
    end

    def workflow_step_information(purchase_request, supplier_fulfillment: nil) # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
      return supplier_fulfillment_step_information(purchase_request, supplier_fulfillment) if supplier_fulfillment

      workflow_state = purchase_request.workflow_state
      return { description: 'Workflow information is unavailable.', actors: [], next_steps: [], status: 'Unknown' } unless workflow_state

      transitions = WorkflowStateTransition.where(workflow_state_id: workflow_state.workflow_state_id).to_a
      next_states = WorkflowState.where(workflow_state_id: transitions.map(&:next_state))
                                 .pluck(:workflow_state_id, :state).to_h

      {
        description: workflow_state.description.presence || "The request is currently at #{workflow_state.state}.",
        actors: workflow_step_actors(workflow_state.workflow_state_id, transitions),
        status: workflow_state.state,
        next_steps: transitions.map do |transition|
          {
            action: transition.action,
            description: workflow_action_description(
              transition.action,
              next_state: next_states[transition.next_state]
            )
          }
        end
      }
    end

    def workflow_action_description(action, next_state: nil)
      WORKFLOW_ACTION_DESCRIPTIONS.fetch(action) do
        "Updates the purchase request and moves it to #{next_state || 'the next workflow step'}."
      end
    end

    def charge_snapshot_label(charge_record)
      "#{charge_display_label(charge_record.charge)} (#{charge_snapshot_value(charge_record)})"
    end

    def charge_snapshot_value(charge_record)
      if charge_record.charge.rate?
        number_to_percentage(charge_record.charge_value * 100, precision: 2, strip_insignificant_zeros: true)
      else
        number_with_delimiter(charge_record.charge_value)
      end
    end

    def show_section?(purchase_request, section) # rubocop:disable Metrics/CyclomaticComplexity,Metrics/AbcSize,Metrics/MethodLength,Metrics/PerceivedComplexity
      state = purchase_request.current_state

      case section.to_sym
      when :request_details
        purchase_request.requester?(current_user) || state.in?(REQUEST_DETAIL_STATES)
      when :item_details
        state.in?(ITEM_DETAIL_STATES)
      when :approval
        (state.in?(APPROVAL_STATES) || purchase_request.requester?(current_user)) &&
          purchase_request.approved_by.present? &&
          purchase_request.approved_on.present?
      when :review
        purchase_request.reviewed_by.present? || purchase_request.reviewed_on.present?
      when :sourcing_qoutations
        state.in?(SOURCING_QOUTATION_STATES) && current_user&.employee_id != purchase_request.initiated_by
      when :supplier_shortlisting
        state.in?(SUPPLIER_SHORTLISTING_STATES) && current_user&.employee_id != purchase_request.initiated_by
      when :shortlisted_supplier_preview
        state.in?(SUPPLIER_PREVIEW_STATES) && purchase_request.shortlisted_suppliers.exists? && !purchase_request.requester?(current_user)
      when :supplier_price_entry
        state.in?(SUPPLIER_PRICE_ENTRY_STATES) && purchase_request.shortlisted_suppliers.exists? && !purchase_request.requester?(current_user)
      when :supplier_selection
        state.in?(SUPPLIER_SELECTION_STATES) &&
          purchase_request.shortlisted_suppliers.exists? &&
          !supplier_fulfillment_started?(purchase_request) &&
          !purchase_request.requester?(current_user)
      when :lpo_supplier_preview
        state.in?(LPO_SUPPLIER_PREVIEW_STATES) &&
          lpo_preview_suppliers(purchase_request).exists? &&
          !supplier_fulfillment_started?(purchase_request) &&
          !purchase_request.requester?(current_user)
      when :supplier_fulfillments
        fulfillments = purchase_request.supplier_fulfillments.where.not(status: %w[delivery_failed lpo_declined])
        fulfillments.exists? && (!purchase_request.requester?(current_user) || fulfillments.where(status: 'pending_item_acceptance').exists?)
      when :tax_rates
        state.in?(TAX_RATE_STATES) && current_user&.employee_id != purchase_request.initiated_by
      when :action_items
        true
      when :lpo_check
        state == 'Pending LPO Check' && purchase_request.actor?(current_user)
      else
        true
      end
    end

    # Block helper for clean ERB syntax
    def render_section_if(purchase_request, section, &block)
      capture(&block) if show_section?(purchase_request, section)
    end

    def lpo_preview_suppliers(purchase_request)
      return purchase_request.selected_suppliers if purchase_request.current_state == 'Pending LPO Check'

      purchase_request.lpo_suppliers
    end

    def supplier_fulfillment_started?(purchase_request)
      purchase_request.supplier_fulfillments.where.not(status: %w[delivery_failed lpo_declined]).exists?
    end

    def action_route_verb(action)
      # 1. Removes the words "Purchase Request" (case insensitive)
      # 2. Strips leading/trailing whitespace
      # 3. Parameterizes with underscores
      #
      # "Approve Purchase Request" -> "approve"
      # "Recall Purchase Request"  -> "recall"
      # "Request IPC"              -> "request_ipc"
      # "Request LPO"              -> "request_lpo"
      action.gsub(/Purchase Request/i, '')
            .strip
            .gsub(/[^a-zA-Z0-9]+/, '_')
            .downcase
            .squeeze('_')
            .delete_prefix('_')
            .delete_suffix('_')
    end

    def form_validation_bypass_actions # rubocop:disable Metrics/MethodLength
      # Actions that change or reverse workflow state without saving form fields.
      [
        'decline purchase request',
        'mark sourcing as failed',
        'mark delivery as failed',
        'choose other vendor',
        'confirm delivery',
        'accept item',
        'decline item',
        'terminate payment request',
        'recall purchase request',
        'rescind purchase request'
      ]
    end

    def quotation_cap_rule(purchase_request)
      case purchase_request.current_state.to_s.downcase
      when 'pending vendor analysis - single quotation'
        'less_than'
      when 'pending price entry - ipc'
        'at_least'
      when 'pending price entry - multiple quotation'
        'between'
      end
    end

    def quotation_cap_threshold(purchase_request)
      case purchase_request.current_state
      when 'Pending Vendor Analysis - Single Quotation',
           'Pending Price Entry - Multiple Quotation'
        PurchaseRequest.multiple_quotations_threshold
      when 'Pending Price Entry - IPC'
        PurchaseRequest.ipc_threshold
      end
    end

    def quotation_cap_upper_threshold(purchase_request)
      PurchaseRequest.ipc_threshold if
        purchase_request.current_state == 'Pending Price Entry - Multiple Quotation'
    end

    def supplier_shortlisting_minimum(purchase_request = @purchase_request)
      return 1 if purchase_request.current_state == 'Pending Vendor Shortlisting - Single Quotation'

      PurchaseRequest.multiple_quotations_required
    end

    def vendor_analysis_charges
      charges_by_name = Charge.where(name: VENDOR_ANALYSIS_CHARGE_NAMES)
                              .includes(:global_property)
                              .index_by(&:name)

      VENDOR_ANALYSIS_CHARGE_NAMES.filter_map { |name| charges_by_name[name] }
    end

    def supplier_withholding_tax_charges
      Charge.where(applies_to_supplier: true).includes(:global_property).order(:name)
    end

    def supplier_withholding_tax_label(charge)
      {
        'service.withholding.tax.rate' => 'Services',
        'supplies.withholding.tax.rate' => 'Supplies'
      }.fetch(charge.name, charge.name.humanize)
    end

    def charge_display_label(charge, charge_value: charge.value)
      label = {
        'levy.rate' => 'Levy',
        'vat.rate' => 'VAT',
        'dmvic.fee' => 'DMVIC Fee',
        'stamp.duty.fee' => 'Stamp Duty Fee',
        'service.withholding.tax.rate' => 'Service Withholding Tax',
        'supplies.withholding.tax.rate' => 'Supplies Withholding Tax'
      }.fetch(charge.name, charge.name.tr('.', ' ').humanize)

      return label unless charge.rate?

      rate = number_to_percentage(charge_value * 100, precision: 2, strip_insignificant_zeros: true)
      "#{label} #{rate}"
    end

    def vendor_analysis_charge_label(charge)
      label = {
        'levy.rate' => 'Attracts Levy?',
        'vat.rate' => 'Attracts VAT?',
        'dmvic.fee' => 'Requires DMVIC Fee?',
        'stamp.duty.fee' => 'Requires Stamp Duty Fee?'
      }.fetch(charge.name, charge.name.humanize)

      "#{label} (#{vendor_analysis_charge_value(charge)})"
    end

    def vendor_analysis_charge_value(charge)
      if charge.rate?
        number_to_percentage(charge.value * 100, precision: 2, strip_insignificant_zeros: true)
      else
        number_with_delimiter(charge.value)
      end
    end

    def supplier_quotation_total(item, quotation)
      return unless quotation

      subtotal = item.quantity.to_d * quotation.unit_price
      total = item.requisition_item_charges.reduce(subtotal) do |running_total, item_charge|
        item_charge.charge.rate? ? running_total + (subtotal * item_charge.charge_value) : running_total + item_charge.charge_value
      end

      total.round(2)
    end

    # Summarises the actual monetary value of the charges recorded against the selected supplier's items.
    # Item fees apply once for every item that attracts them; a supplier charge, such as withholding tax,
    # applies once to the supplier's total quoted amount.
    def supplier_quotation_charge_summaries(supplier, quotations)
      item_charge_summaries = quotations.flat_map do |quotation|
        item = quotation.requisition_item
        subtotal = item.quantity.to_d * quotation.unit_price

        item.requisition_item_charges.map do |item_charge|
          charge_summary(item_charge, subtotal)
        end
      end

      supplier_subtotal = quotations.sum do |quotation|
        item = quotation.requisition_item
        item.quantity.to_d * quotation.unit_price
      end
      supplier_charge_summaries = supplier.requisition_supplier_charges.filter_map do |supplier_charge|
        next unless supplier_charge.charge.applies_to_supplier?

        charge_summary(supplier_charge, supplier_subtotal)
      end

      (item_charge_summaries + supplier_charge_summaries)
        .group_by { |summary| [summary[:charge].id, summary[:charge_value]] }
        .map do |(_charge_id, _charge_value), summaries|
          summaries.first.merge(amount: summaries.sum { |summary| summary[:amount] }.round(2))
        end
        .sort_by do |summary|
          charge_name = summary[:charge].name
          [VENDOR_ANALYSIS_CHARGE_NAMES.index(charge_name) || VENDOR_ANALYSIS_CHARGE_NAMES.length, charge_name]
        end
    end

    # Supplier withholding is only deducted for payment-voucher review. LPO previews stay gross.
    def supplier_quotation_grand_total(quotations, charge_summaries, deduct_withholding: false)
      quoted_value = quotations.sum do |quotation|
        quotation.requisition_item.quantity.to_d * quotation.unit_price
      end
      charge_total = charge_summaries.sum do |summary|
        withholding = summary[:charge].applies_to_supplier?
        next -summary[:amount] if withholding && deduct_withholding
        next 0 if withholding

        summary[:amount]
      end

      (quoted_value + charge_total).round(2)
    end

    def charge_summary(charge_record, subtotal)
      charge = charge_record.charge
      charge_value = charge_record.charge_value

      {
        charge:,
        charge_value:,
        amount: charge.rate? ? subtotal * charge_value : charge_value
      }
    end

    def supplier_fulfillment_status_label(fulfillment)
      SUPPLIER_FULFILLMENT_STATUS_LABELS.fetch(fulfillment.status, fulfillment.status.humanize)
    end

    def supplier_fulfillment_status_class(fulfillment)
      case fulfillment.status
      when 'completed' then 'text-bg-success'
      when 'payment_terminated' then 'text-bg-danger'
      when 'delivery_failed' then 'text-bg-danger'
      else 'bg-primary-subtle text-primary-emphasis border-primary-subtle'
      end
    end

    def cap_limit(route_type) # rubocop:disable Metrics/MethodLength
      threshold = PurchaseRequest.ipc_threshold

      if route_type.to_s.downcase == 'pending vendor shortlisting - ipc'
        {
          min: threshold,
          placeholder: "value not less than #{threshold}"
        }
      else
        {
          max: threshold - 1,
          placeholder: "value not more or equal to #{threshold}"
        }
      end
    end

    # budget line id => category. The ids are strings because they become the keys of the JSON the filter reads.
    def budget_line_category_map
      @budget_line_category_map ||= BudgetLine.order(BudgetLine.primary_key)
                                              .pluck(BudgetLine.primary_key, :category)
                                              .to_h { |id, category| [id.to_s, category] }
    end

    # categories in the order the budget lines were seeded, which is the csv column order
    def budget_line_categories
      budget_line_category_map.values.compact.uniq
    end

    private

    def supplier_fulfillment_step_information(purchase_request, fulfillment)
      supplier_name = fulfillment.supplier.name

      step = case fulfillment.status
      when 'pending_lpo_request_submission'
        {
          description: supplier_fulfillment_seeded_description(
            fulfillment,
            "The LPO request for #{supplier_name} is ready for preparation."
          ),
          actors: ['the finance team'],
          next_steps: [{ action: 'Prepare LPO Request', description: 'Sends this supplier LPO request for finance review.' }]
        }
      when 'pending_lpo_review_finance'
        {
          description: supplier_fulfillment_seeded_description(
            fulfillment,
            "The LPO request for #{supplier_name} is awaiting finance review."
          ),
          actors: ['the finance team'],
          next_steps: [
            { action: 'Approve LPO Request', description: 'Sends this supplier LPO request to the Executive Director for approval.' },
            { action: 'Decline LPO Request', description: 'Closes this supplier LPO request.' }
          ]
        }
      when 'pending_lpo_review_ed'
        {
          description: supplier_fulfillment_seeded_description(
            fulfillment,
            "The LPO request for #{supplier_name} is awaiting Executive Director approval."
          ),
          actors: ['the Executive Director'],
          next_steps: [
            { action: 'Approve LPO Request', description: 'Approves this supplier LPO and sends its documents.' },
            { action: 'Decline LPO Request', description: 'Closes this supplier LPO request.' }
          ]
        }
      when 'pending_delivery_confirmation'
        {
          description: supplier_fulfillment_seeded_description(
            fulfillment,
            "Items from #{supplier_name} are awaiting delivery confirmation."
          ),
          actors: ['the finance team'],
          next_steps: [{ action: 'Confirm Delivery', description: 'Moves this supplier fulfillment to item acceptance.' }]
        }
      when 'pending_item_acceptance'
        {
          description: supplier_fulfillment_seeded_description(
            fulfillment,
            "The requester must confirm whether the items delivered by #{supplier_name} were accepted."
          ),
          actors: ['the requester'],
          next_steps: [
            { action: 'Accept Items', description: 'Makes this supplier fulfillment ready for payment preparation.' },
            { action: 'Decline Items', description: 'Returns this supplier fulfillment to delivery confirmation.' }
          ]
        }
      when 'pending_payment_request'
        {
          description: supplier_fulfillment_seeded_description(
            fulfillment,
            "Accepted items from #{supplier_name} are ready for payment request preparation."
          ),
          actors: ['the finance team'],
          next_steps: [
            { action: 'Prepare Payment Request', description: 'Sends this supplier fulfillment for finance review.' },
            { action: 'Terminate Payment Request', description: 'Closes this supplier payment request.' }
          ]
        }
      when 'pending_payment_request_review_finance'
        {
          description: supplier_fulfillment_seeded_description(
            fulfillment,
            "The payment request for #{supplier_name} is awaiting finance review."
          ),
          actors: ['the finance team'],
          next_steps: [
            { action: 'Approve Payment Request', description: 'Sends this supplier fulfillment to the Executive Director for approval.' },
            { action: 'Terminate Payment Request', description: 'Closes this supplier payment request.' }
          ]
        }
      when 'pending_payment_request_review_ed'
        {
          description: supplier_fulfillment_seeded_description(
            fulfillment,
            "The payment request for #{supplier_name} is awaiting Executive Director approval."
          ),
          actors: ['the Executive Director'],
          next_steps: [
            { action: 'Approve Payment Request', description: 'Completes this supplier fulfillment and sends its payment voucher.' },
            { action: 'Terminate Payment Request', description: 'Closes this supplier payment request.' }
          ]
        }
      when 'completed'
        {
          description: supplier_fulfillment_seeded_description(
            fulfillment,
            "The fulfillment for #{supplier_name} is complete."
          ),
          actors: [],
          next_steps: []
        }
      when 'payment_terminated'
        { description: "The payment request for #{supplier_name} was terminated.", actors: [], next_steps: [] }
      else
        { description: "The fulfillment for #{supplier_name} is being processed.", actors: [], next_steps: [] }
      end

      step.merge(
        status: SUPPLIER_FULFILLMENT_STATUS_LABELS[fulfillment.status] || fulfillment.status.humanize
      )
    end

    def supplier_fulfillment_seeded_description(fulfillment, fallback)
      state_name = SUPPLIER_FULFILLMENT_WORKFLOW_STATES[fulfillment.status]
      WorkflowState.find_by(state: state_name)&.description.presence || fallback
    end

    def workflow_step_actors(workflow_state_id, transitions) # rubocop:disable Metrics/AbcSize,Metrics/CyclomaticComplexity,Metrics/MethodLength,Metrics/PerceivedComplexity
      workflow_state = WorkflowState.find_by(workflow_state_id: workflow_state_id)
      actors = []
      actors << 'the IPC committee chair' if workflow_state&.state&.end_with?(' - IPC')
      actors << 'the requester' if transitions.any?(&:by_owner?)
      actors << "the requester's supervisor" if transitions.any?(&:by_supervisor?)

      if transitions.any? { |transition| !transition.by_owner? && !transition.by_supervisor? }
        designation_ids = WorkflowStateActor.where(workflow_state_id: workflow_state_id)
                                            .pluck(:employee_designation_id)
        actors.concat(Designation.where(designation_id: designation_ids).order(:designated_role).pluck(:designated_role))
      end

      actors.uniq
    end
  end
end
