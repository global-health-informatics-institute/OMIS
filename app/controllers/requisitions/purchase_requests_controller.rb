# frozen_string_literal: true

module Requisitions
  class PurchaseRequestsController < ApplicationController # rubocop:disable Style/Documentation,Metrics/ClassLength
    TRANSITION_ACTIONS = {
      create: 'submitted',
      recall: 'recalled',
      rescind: 'rescinded',
      resubmit: 'resubmitted',
      approve: 'approved',
      decline: 'declined',
      route_to_ipc_vendor_analysis: 'routed for IPC review',
      forward_to_vendor_analysis: 'routed for a single quotation',
      route_to_multiple_vendor_quotations: 'routed for multiple quotations',
      save_vendor_details: 'saved shortlisted supplier details',
      route_to_lpo: 'routed to LPO processing',
      mark_sourcing_as_failed: 'marked as sourcing unsuccessful',
      save_qoutation: 'updated with a supplier quotation',
      route_to_lpo_request: 'routed for LPO preparation',
      forward_to_payment_request: 'forwarded for payment request preparation',
      prepare_lpo_request: 'prepared for LPO review',
      approve_lpo_request: 'approved at the LPO review stage',
      decline_lpo_request: 'declined at the LPO review stage',
      choose_other_vendor: 'returned for another vendor selection',
      select_vendor: 'selected suppliers',
      confirm_delivery: 'confirmed as delivered',
      source_replacement_quote: 'marked the supplier delivery as failed and requested another quotation',
      mark_delivery_as_failed: 'marked as delivery unsuccessful',
      accept_item: 'accepted',
      decline_item: 'declined',
      prepare_payment_request: 'prepared for payment request review',
      approve_payment_request: 'approved at the payment request review stage',
      terminate_payment_request: 'terminated'
    }.freeze

    after_action :notify_transition_recipients, only: TRANSITION_ACTIONS.keys

    def index
      @purchase_requests = Requisition.where(
        request_type: 'purchase request'
      ).order(created_at: :desc).limit(10)
    end

    def new
      # This variable is already initialized in parent controller (RequisitionController)
    end

    def create
      @purchase_request = PurchaseRequestCreateService.create(permit_purchase_request_params)
      flash[:notice] = 'Purchase request successfully submitted'
      redirect_to controller: 'requisitions/purchase_requests', action: 'show', id: @purchase_request.requisition_id
    end

    def show
      @purchase_request = PurchaseRequestShowService.show(params[:id])
      @focused_supplier_fulfillment = @purchase_request.supplier_fulfillments.find_by(
        id: params[:supplier_fulfillment_id]
      ) if params[:supplier_fulfillment_id].present?
      load_possible_actions
    end

    # State: Pending Supervisor Approval
    def recall
      @purchase_request = PurchaseRequestRecallService.recall(params[:id])
      flash[:notice] = 'Purchase request successfully recalled'
      redirect_to controller: 'requisitions/purchase_requests', action: 'show', id: @purchase_request.requisition_id
    end

    def rescind
      @purchase_request = PurchaseRequestRescindService.rescind(params[:id])
      flash[:notice] = 'Purchase request successfully rescinded'
      redirect_to controller: 'requisitions/purchase_requests', action: 'show', id: @purchase_request.requisition_id
    end

    def resubmit # rubocop:disable Metrics/MethodLength
      # Pass the permitted parameters to the service, or an empty hash if none were sent
      safe_params = params[:purchase_request].present? ? permit_purchase_request_params : {}

      @purchase_request = PurchaseRequestResubmitService.call(
        id: params[:id],
        params: safe_params
      )

      redirect_to controller: 'requisitions/purchase_requests', action: 'show', id: @purchase_request.requisition_id
    rescue ActiveRecord::RecordInvalid => e
      # If they tried to resubmit but left a required field blank
      @purchase_request = e.record
      @skip_state_transition_notification = true
      load_possible_actions

      flash.now[:alert] = 'Please fix the errors before resubmitting.'
      render :edit, status: :unprocessable_entity
    end

    def approve # rubocop:disable Metrics/AbcSize
      @purchase_request = PurchaseRequestApproveService.approve(
        requisition_id: params[:id],
        approved_by: current_user&.employee&.employee_id || current_user&.id
      )

      flash[:notice] = 'Purchase request successfully approved'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    rescue ActiveRecord::RecordNotFound, ActiveRecord::RecordInvalid => e
      flash[:alert] = "Failed to approve request: #{e.message}"
      redirect_to requisitions_purchase_requests_path
    end

    def decline
      @purchase_request = PurchaseRequestDeclineService.decline(
        requisition_id: params[:id],
        reviewed_by: current_user&.employee&.employee_id || current_user&.id
      )
      flash[:notice] = 'Purchase request successfully declined'
      redirect_to controller: 'requisitions/purchase_requests', action: 'show', id: @purchase_request.requisition_id
    end
    # end of state: Pending Supervisor Approval

    def update
      @purchase_request = PurchaseRequestUpdateService.update(params[:id])
      flash[:notice] = 'Purchase request successfully updated'
      redirect_to controller: 'requisitions/purchase_requests', action: 'show', id: @purchase_request.requisition_id
    end

    def schedule_ipc_meeting
      @purchase_request = PurchaseRequestShowService.show(params[:id])
      @committee_meeting = @purchase_request.committee_meetings.build(
        scheduled_on: 1.hour.from_now.change(sec: 0)
      )
      @committees = Committee.active.order(:name)
    end

    def route_to_ipc_vendor_analysis # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
      @purchase_request = PurchaseRequestIpcRouteService.route_to_ipc(
        params[:id],
        committee_id: committee_meeting_params[:committee_id],
        meeting_on: committee_meeting_params[:scheduled_on],
        scheduled_by: workflow_actor_id
      )
      flash[:notice] = 'Committee meeting scheduled and members notified'
      redirect_to controller: 'requisitions/purchase_requests', action: 'show', id: @purchase_request.requisition_id
    rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound => e
      @skip_state_transition_notification = true
      @purchase_request = PurchaseRequestShowService.show(params[:id])
      @committee_meeting = e.is_a?(ActiveRecord::RecordInvalid) ? e.record : @purchase_request.committee_meetings.build
      @committee_meeting.errors.add(:base, e.message) if e.is_a?(ActiveRecord::RecordNotFound)
      @committees = Committee.active.order(:name)
      render :schedule_ipc_meeting, status: :unprocessable_entity
    end

    def forward_to_vendor_analysis
      @purchase_request = PurchaseRequestVendorAnalysisRouteService.forward(params[:id])
      flash[:notice] = 'Purchase request successfully updated'
      redirect_to controller: 'requisitions/purchase_requests', action: 'show', id: @purchase_request.requisition_id
    end

    def route_to_multiple_vendor_quotations
      @purchase_request = PurchaseRequestVendorAnalysisRouteService.route_to_multiple_quotations(params[:id])
      flash[:notice] = 'Purchase request routed for multiple quotations'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def save_vendor_details
      @purchase_request = PurchaseRequestSaveVendorDetailsService.call(
        id: params[:id],
        suppliers_params: supplier_params
      )
      flash[:notice] = 'Supplier details saved successfully'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    rescue ActiveRecord::RecordInvalid => e
      @purchase_request = e.record
      @skip_state_transition_notification = true
      load_possible_actions
      flash.now[:alert] = 'Enter valid supplier details and choose the withholding tax type.'
      render :show, status: :unprocessable_entity
    end

    def route_to_lpo
      @purchase_request = PurchaseRequestLpoRouteService.route_to_lpo(params[:id])
      flash[:notice] = 'Purchase request successfully updated'
      redirect_to controller: 'requisitions/purchase_requests', action: 'show', id: @purchase_request.requisition_id
    end

    def mark_sourcing_as_failed
      @purchase_request = PurchaseRequestMarkSourcingAsFailedService.mark_sourcing_as_failed(params[:id])
      flash[:notice] = 'Purchase request successfully updated'
      redirect_to controller: 'requisitions/purchase_requests', action: 'show', id: @purchase_request.requisition_id
    end

    def save_qoutation # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
      safe_params = params[:purchase_request].present? ? permit_purchase_request_params : {}
      item_pricing_params = params.permit(
        quotation_item_unit_prices: {},
        quotation_item_charges: {},
        quotation_item_availability: {}
      )

      @purchase_request = PurchaseRequestSaveQoutationService.call(
        id: params[:id],
        params: safe_params,
        item_unit_prices: item_pricing_params[:quotation_item_unit_prices].to_h,
        item_charge_ids: item_pricing_params[:quotation_item_charges].to_h,
        item_availability: item_pricing_params[:quotation_item_availability].to_h
      )

      flash[:notice] = 'Quotation saved successfully'
      redirect_to controller: 'requisitions/purchase_requests', action: 'show', id: @purchase_request.requisition_id
    rescue ActiveRecord::RecordInvalid => e
      @purchase_request = e.record.is_a?(PurchaseRequest) ? e.record : PurchaseRequest.find(params[:id])
      unless e.record.equal?(@purchase_request)
        e.record.errors.full_messages.each { |message| @purchase_request.errors.add(:base, message) }
      end
      @skip_state_transition_notification = true
      load_possible_actions

      flash.now[:alert] = e.record.errors.full_messages.presence&.join(' ') ||
                          'Enter a supplier and a positive total cost for every item.'
      render :show, status: :unprocessable_entity
    end

    def route_to_lpo_request
      @purchase_request = PurchaseRequestSaveLpoAcceptancesService.call(
        id: params[:id],
        acceptances: supplier_lpo_acceptance_params,
        transition_action: 'Route to LPO Request'
      )
      flash[:notice] = if @purchase_request.current_state == 'Pending Payment Request'
                         @transition_action_description = 'forwarded for payment request preparation because no selected supplier accepts an LPO'
                         'No selected supplier accepts an LPO; purchase request forwarded for payment request preparation'
                       else
                         @transition_action_description = 'routed for LPO preparation'
                         'Purchase request routed for LPO submission'
                       end
      fulfillment = @purchase_request.supplier_fulfillments.order(:id).first
      redirect_to requisitions_purchase_request_path(@purchase_request, supplier_fulfillment_id: fulfillment.id)
    rescue ActiveRecord::RecordInvalid => e
      render_lpo_check_errors(e)
    end

    def forward_to_payment_request
      @purchase_request = PurchaseRequestSaveLpoAcceptancesService.call(
        id: params[:id],
        acceptances: supplier_lpo_acceptance_params,
        transition_action: 'Forward to Payment Request'
      )
      flash[:notice] = 'Purchase request forwarded to payment request'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    rescue ActiveRecord::RecordInvalid => e
      render_lpo_check_errors(e)
    end

    def prepare_lpo_request
      return prepare_supplier_lpo_request if params[:supplier_fulfillment_id].present?

      @purchase_request = PurchaseRequestPrepareLpoService.prepare_lpo_request(
        params[:id], prepared_by: workflow_actor_id
      )
      flash[:notice] = "Purchase request's LPO has been prepared"
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def approve_lpo_request
      return approve_supplier_lpo_request if params[:supplier_fulfillment_id].present?

      @purchase_request = PurchaseRequestApproveLpoService.approve_lpo_request(
        params[:id], approved_by: workflow_actor_id
      )
      flash[:notice] = 'LPO request approved'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def decline_lpo_request
      return decline_supplier_lpo_request if params[:supplier_fulfillment_id].present?

      @purchase_request = PurchaseRequestDeclineLpoService.decline_lpo_request(
        params[:id],
        supplier_id: params[:supplier_id]
      )
      flash[:notice] = 'LPO request declined'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def choose_other_vendor
      @purchase_request = PurchaseRequestChooseOtherVendorService.choose_other_vendor(params[:id])
      flash[:notice] = 'Purchase request returned for another vendor selection'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def select_vendor # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
      @purchase_request = PurchaseRequestSelectVendorService.call(
        id: params[:id],
        selected_supplier_ids: selected_supplier_params,
        selection_reason: params[:vendor_selection_reason]
      )
      flash[:notice] = 'Suppliers selected successfully'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    rescue ActiveRecord::RecordInvalid => e
      @purchase_request = e.record
      @skip_state_transition_notification = true
      load_possible_actions
      flash.now[:alert] = 'Select an available supplier for every item and provide a reason.'
      render :show, status: :unprocessable_entity
    end

    def confirm_delivery
      @purchase_request = PurchaseRequestConfirmDeliveryService.confirm_delivery(params[:id])
      flash[:notice] = 'Delivery confirmed and awaiting requester acceptance'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def mark_delivery_as_failed
      @purchase_request = PurchaseRequestMarkDeliveryAsFailedService.mark_delivery_as_failed(params[:id])
      flash[:notice] = 'Delivery marked as failed'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def confirm_supplier_delivery
      fulfillment = PurchaseRequestSupplierFulfillmentService.confirm_delivery(
        purchase_request_id: params[:id],
        fulfillment_id: params[:supplier_fulfillment_id]
      )
      notify_supplier_fulfillment_transition(fulfillment, 'confirmed as delivered')
      flash[:notice] = "Delivery from #{fulfillment.supplier.name} confirmed and awaiting requester acceptance"
      redirect_to requisitions_purchase_request_path(params[:id], supplier_fulfillment_id: fulfillment.id)
    end

    def source_replacement_quote
      @purchase_request = PurchaseRequestSupplierFulfillmentService.source_replacement_quote(
        purchase_request_id: params[:id],
        fulfillment_id: params[:supplier_fulfillment_id]
      )
      flash[:notice] = 'Supplier delivery marked as failed; source another quotation'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def mark_supplier_quote_as_failed
      @purchase_request = PurchaseRequestSupplierFulfillmentService.mark_quote_as_failed(
        purchase_request_id: params[:id],
        fulfillment_id: params[:supplier_fulfillment_id]
      )
      flash[:notice] = 'Supplier quotation marked as failed'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def accept_supplier_items
      fulfillment = PurchaseRequestSupplierFulfillmentService.accept_item(
        purchase_request_id: params[:id],
        fulfillment_id: params[:supplier_fulfillment_id]
      )
      notify_supplier_fulfillment_transition(fulfillment, 'updated after the delivered items were accepted')
      flash[:notice] = "Items from #{fulfillment.supplier.name} accepted and ready for payment request preparation"
      redirect_to requisitions_purchase_request_path(params[:id], supplier_fulfillment_id: fulfillment.id)
    end

    def decline_supplier_items
      fulfillment = PurchaseRequestSupplierFulfillmentService.decline_item(
        purchase_request_id: params[:id],
        fulfillment_id: params[:supplier_fulfillment_id]
      )
      notify_supplier_fulfillment_transition(fulfillment, 'returned for delivery confirmation')
      flash[:notice] = "Items from #{fulfillment.supplier.name} returned for delivery confirmation"
      redirect_to requisitions_purchase_request_path(params[:id], supplier_fulfillment_id: fulfillment.id)
    end

    def prepare_supplier_payment_request
      fulfillment = PurchaseRequestSupplierFulfillmentService.prepare_payment_request(
        purchase_request_id: params[:id],
        fulfillment_id: params[:supplier_fulfillment_id],
        prepared_by: workflow_actor_id
      )
      notify_supplier_fulfillment_transition(fulfillment, 'prepared for payment request review')
      flash[:notice] = "Payment request for #{fulfillment.supplier.name} prepared for finance review"
      redirect_to requisitions_purchase_request_path(params[:id], supplier_fulfillment_id: fulfillment.id)
    end

    def approve_supplier_payment_request
      fulfillment = PurchaseRequestSupplierFulfillmentService.approve_payment_request(
        purchase_request_id: params[:id],
        fulfillment_id: params[:supplier_fulfillment_id],
        approved_by: workflow_actor_id
      )
      notify_supplier_fulfillment_transition(fulfillment, 'approved at the payment request review stage')
      flash[:notice] = if fulfillment.completed?
                         "Payment request for #{fulfillment.supplier.name} approved and payment voucher sent"
                       else
                         "Payment request for #{fulfillment.supplier.name} approved"
                       end
      redirect_to requisitions_purchase_request_path(params[:id], supplier_fulfillment_id: fulfillment.id)
    end

    def terminate_supplier_payment_request
      fulfillment = PurchaseRequestSupplierFulfillmentService.terminate_payment_request(
        purchase_request_id: params[:id],
        fulfillment_id: params[:supplier_fulfillment_id]
      )
      notify_supplier_fulfillment_transition(fulfillment, 'terminated at the payment request stage')
      flash[:notice] = "Payment request for #{fulfillment.supplier.name} terminated"
      redirect_to requisitions_purchase_request_path(params[:id], supplier_fulfillment_id: fulfillment.id)
    end

    def accept_item
      @purchase_request = PurchaseRequestAcceptItemService.accept_item(params[:id])
      flash[:notice] = 'Item accepted and forwarded for payment request'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def decline_item
      @purchase_request = PurchaseRequestDeclineItemService.decline_item(params[:id])
      flash[:notice] = 'Item declined and returned for delivery confirmation'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def prepare_payment_request
      @purchase_request = PurchaseRequestPreparePaymentRequestService.prepare_payment_request(
        params[:id], prepared_by: workflow_actor_id
      )
      flash[:notice] = 'Payment request prepared and sent for finance review'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def approve_payment_request
      @purchase_request = PurchaseRequestApprovePaymentRequestService.approve_payment_request(
        params[:id], approved_by: workflow_actor_id
      )
      flash[:notice] = if @purchase_request.current_state == 'Purchase Request Complete'
                         'Payment request approved and payment voucher sent'
                       else
                         'Payment request approved'
                       end
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def terminate_payment_request
      @purchase_request = PurchaseRequestTerminatePaymentRequestService.terminate_payment_request(params[:id])
      flash[:notice] = 'Payment request terminated'
      redirect_to requisitions_purchase_request_path(@purchase_request)
    end

    def destroy; end

    private

    def prepare_supplier_lpo_request
      fulfillment = PurchaseRequestSupplierFulfillmentService.prepare_lpo_request(
        purchase_request_id: params[:id],
        fulfillment_id: params[:supplier_fulfillment_id],
        prepared_by: workflow_actor_id
      )
      notify_supplier_fulfillment_transition(fulfillment, 'prepared for LPO review')
      flash[:notice] = "LPO request for #{fulfillment.supplier.name} prepared for finance review"
      redirect_to requisitions_purchase_request_path(params[:id], supplier_fulfillment_id: fulfillment.id)
    end

    def approve_supplier_lpo_request
      fulfillment = PurchaseRequestSupplierFulfillmentService.approve_lpo_request(
        purchase_request_id: params[:id],
        fulfillment_id: params[:supplier_fulfillment_id],
        approved_by: workflow_actor_id
      )
      notify_supplier_fulfillment_transition(fulfillment, 'approved at the LPO review stage')
      flash[:notice] = if fulfillment.pending_delivery_confirmation?
                         "LPO request for #{fulfillment.supplier.name} approved and LPO documents sent"
                       else
                         "LPO request for #{fulfillment.supplier.name} approved"
                       end
      redirect_to requisitions_purchase_request_path(params[:id], supplier_fulfillment_id: fulfillment.id)
    end

    def decline_supplier_lpo_request
      fulfillment = PurchaseRequestSupplierFulfillmentService.decline_lpo_request(
        purchase_request_id: params[:id],
        fulfillment_id: params[:supplier_fulfillment_id]
      )
      notify_supplier_fulfillment_transition(fulfillment, 'declined at the LPO review stage')
      flash[:notice] = "LPO request for #{fulfillment.supplier.name} declined"
      redirect_to requisitions_purchase_request_path(params[:id], supplier_fulfillment_id: fulfillment.id)
    end

    def notify_supplier_fulfillment_transition(fulfillment, action_description)
      PurchaseRequestStateTransitionNotificationService.notify_supplier_fulfillment_transition(
        fulfillment.purchase_request,
        fulfillment,
        action_description:
      )
    end

    def permit_purchase_request_params # rubocop:disable Metrics/MethodLength
      params.require(:purchase_request).permit(
        :project_id,
        :donor_id,
        :initiated_by,
        :initiated_on,
        :purpose,
        :vendor_name,
        requisition_items_attributes: [
          :id, :item_name, :item_description, :quantity, :_destroy,
          { requisition_budget_line_attributes: %i[id budget_line_id _destroy] }
        ],
        requisition_donor_attributes: %i[id donor_id _destroy],
        purchase_request_detail_attributes: %i[
          id department_id unit_price attracts_levy attracts_vat vendor_mobile_number vendor_email
        ]
      )
    end

    def supplier_params
      params.permit(suppliers: %i[name mobile_number email withholding_tax_charge_id])
            .fetch(:suppliers, {})
            .to_h
            .transform_values(&:symbolize_keys)
    end

    def selected_supplier_params
      params.permit(selected_supplier_ids: {}).fetch(:selected_supplier_ids, {}).to_h
    end

    def supplier_lpo_acceptance_params
      params.permit(supplier_lpo_acceptances: {}).fetch(:supplier_lpo_acceptances, {}).to_h
    end

    def render_lpo_check_errors(error)
      @purchase_request = error.record
      @skip_state_transition_notification = true
      load_possible_actions
      flash.now[:alert] = 'Record whether every selected supplier accepts an LPO.'
      render :show, status: :unprocessable_entity
    end

    def committee_meeting_params
      params.require(:committee_meeting).permit(:committee_id, :scheduled_on)
    end

    def load_possible_actions # rubocop:disable Metrics/MethodLength
      is_requester = @purchase_request.requester?(current_user)
      current_employee = current_user&.employee
      acting_employees = [current_employee, *current_employee&.active_leave_stand_ins]
                         .compact
                         .uniq(&:employee_id)
      is_supervisor = acting_employees.any? do |actor|
        actor.current_supervisees.pluck(:supervisee).include?(@purchase_request.initiated_by)
      end

      @possible_actions = @purchase_request.available_actions(
        user: current_user,
        is_owner: is_requester,
        is_supervisor: is_supervisor,
        owner_only: is_requester && acting_employees.one?,
        acting_employees: acting_employees
      )
    end

    def workflow_actor_id
      current_user&.employee&.employee_id || current_user&.id
    end

    def notify_transition_recipients
      return if @skip_state_transition_notification || @purchase_request.blank?

      PurchaseRequestStateTransitionNotificationService.call(
        @purchase_request,
        action_description: @transition_action_description || TRANSITION_ACTIONS.fetch(action_name.to_sym)
      )
    end
  end
end
