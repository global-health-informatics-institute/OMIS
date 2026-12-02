# frozen_string_literal: true

class PurchaseRequestPendingActionsService # rubocop:disable Style/Documentation
  TERMINAL_STATES = [
    'Purchase Request Recalled',
    'Purchase Request Rescinded',
    'Purchase Request Declined',
    'Purchase Request Complete'
  ].freeze

  # A mixed request may have direct-payment suppliers while another supplier's
  # LPO is still being prepared or approved. Those LPO actions remain parent
  # actions; all later work belongs exclusively to SupplierFulfillment.
  PARENT_ACTIONABLE_AFTER_SPLIT_STATES = [
    'Pending LPO Request Submission',
    'Pending LPO Review - Finance Team',
    'Pending LPO Review - ED'
  ].freeze

  class << self
    def for(employee)
      new(employee).call
    end
  end

  def initialize(employee)
    @employee = employee
  end

  def call
    parent_request_actions + supplier_fulfillment_actions
  end

  private

  attr_reader :employee

  def parent_request_actions
    purchase_requests.where(requisition_id: pending_request_ids)
                     .includes(:workflow_state)
                     .order(created_at: :desc)
                     .reject { |purchase_request| supplier_fulfillment_owns_actions?(purchase_request) }
                     .map do |purchase_request|
      [
        action_description(purchase_request),
        "/requisitions/purchase_requests/#{purchase_request.requisition_id}",
        'purchase_requests'
      ]
    end
  end

  def supplier_fulfillment_owns_actions?(purchase_request)
    supplier_fulfillment_request_ids.include?(purchase_request.requisition_id) &&
      !purchase_request.current_state.in?(PARENT_ACTIONABLE_AFTER_SPLIT_STATES)
  end

  def supplier_fulfillment_request_ids
    @supplier_fulfillment_request_ids ||= SupplierFulfillment.distinct.pluck(:requisition_id)
  end

  def supplier_fulfillment_actions
    delivery_fulfillment_actions + item_acceptance_fulfillment_actions + payment_request_fulfillment_actions
  end

  def delivery_fulfillment_actions
    SupplierFulfillment.includes(:supplier, purchase_request: :initiator)
                       .where(requisition_id: actor_request_ids | stand_in_actor_request_ids,
                              status: 'pending_delivery_confirmation')
                       .map { |fulfillment| fulfillment_action(fulfillment, 'Confirm delivery') }
  end

  def item_acceptance_fulfillment_actions
    SupplierFulfillment.joins(:purchase_request)
                       .includes(:supplier, purchase_request: :initiator)
                       .where(status: 'pending_item_acceptance', requisitions: { initiated_by: employee.id })
                       .map { |fulfillment| fulfillment_action(fulfillment, 'Accept items from') }
  end

  def payment_request_fulfillment_actions
    SupplierFulfillment::PAYMENT_WORKFLOW_STATES.filter_map do |status, state_name|
      next unless employee_can_act_on_state?(state_name)

      SupplierFulfillment.includes(:supplier, purchase_request: :initiator)
                         .where(status:)
                         .map { |fulfillment| fulfillment_action(fulfillment, payment_action_label(status)) }
    end.flatten(1)
  end

  def payment_action_label(status)
    {
      'pending_payment_request' => 'Prepare payment request for',
      'pending_payment_request_review_finance' => 'Review payment request for',
      'pending_payment_request_review_ed' => 'Approve payment request for'
    }.fetch(status)
  end

  def fulfillment_action(fulfillment, action)
    purchase_request = fulfillment.purchase_request
    [
      "#{action} #{fulfillment.supplier.name} for #{purchase_request.purpose}",
      fulfillment_path(purchase_request, fulfillment),
      'purchase_requests'
    ]
  end

  def fulfillment_path(purchase_request, fulfillment)
    Rails.application.routes.url_helpers.requisitions_purchase_request_path(
      purchase_request.requisition_id,
      supplier_fulfillment_id: fulfillment.id
    )
  end

  def action_description(purchase_request)
    requester = if purchase_request.initiated_by == employee.id
                  'your purchase request'
                else
                  "purchase request by #{purchase_request.initiated_by_full_name}"
                end

    "Review #{requester} for #{purchase_request.purpose}. Requested #{requested_on(purchase_request)}"
  end

  def pending_request_ids
    actor_request_ids | requester_request_ids | stand_in_actor_request_ids
  end

  def requested_on(purchase_request)
    days_ago = (Date.current - purchase_request.created_at.to_date).to_i

    case days_ago
    when 0 then 'today'
    when 1 then 'yesterday'
    else "#{days_ago} days ago"
    end
  end

  def actor_request_ids
    actor_request_ids_for(employee)
  end

  def stand_in_actor_request_ids
    return [] unless employee.active_leave_stand_in?

    employee.active_leave_stand_ins.flat_map { |actor| actor_request_ids_for(actor) }
  end

  def actor_request_ids_for(actor)
    designation_request_ids_for(actor) | supervisor_request_ids_for(actor)
  end

  def employee_can_act_on_state?(state_name)
    state_id = WorkflowState.find_by(state: state_name)&.workflow_state_id
    return false unless state_id

    actor_designation_ids = WorkflowStateActor.where(workflow_state_id: state_id)
                                              .pluck(:employee_designation_id)
    acting_employees = [employee, *employee.active_leave_stand_ins].uniq(&:employee_id)

    acting_employees.any? do |actor|
      actor.current_designations.where(designation_id: actor_designation_ids).exists?
    end
  end

  def designation_request_ids_for(actor)
    state_ids = WorkflowStateActor.where(
      employee_designation_id: actor.current_designations.pluck(:designation_id)
    ).pluck(:workflow_state_id)

    purchase_requests.where(workflow_state_id: state_ids).pluck(:requisition_id)
  end

  def supervisor_request_ids_for(actor)
    supervisee_ids = actor.current_supervisees.pluck(:supervisee)
    return [] if supervisee_ids.empty?

    supervisor_state_ids = WorkflowStateTransition.where(by_supervisor: true).pluck(:workflow_state_id)
    purchase_requests.where(initiated_by: supervisee_ids, workflow_state_id: supervisor_state_ids)
                     .pluck(:requisition_id)
  end

  def requester_request_ids
    purchase_requests.joins(:workflow_state)
                     .where(initiated_by: employee.id)
                     .where.not(workflow_states: { state: TERMINAL_STATES })
                     .pluck(:requisition_id)
  end

  def purchase_requests
    @purchase_requests ||= PurchaseRequest.where(requisition_type: 'Purchase Request')
  end
end
