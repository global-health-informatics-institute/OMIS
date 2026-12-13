# frozen_string_literal: true

class PurchaseRequestStateTransitionNotificationService # rubocop:disable Style/Documentation,Metrics/ClassLength
  class << self
    def call(purchase_request, action_description:)
      new(purchase_request, action_description).call
    end

    def notify_requester_to_accept_supplier_items(purchase_request, fulfillment)
      new(purchase_request, nil).notify_requester_to_accept_supplier_items(fulfillment)
    end

    def notify_supplier_fulfillment_transition(purchase_request, fulfillment, action_description:)
      new(purchase_request, action_description).notify_supplier_fulfillment_transition(fulfillment)
    end
  end

  def initialize(purchase_request, action_description)
    @purchase_request = purchase_request
    @action_description = action_description
  end

  def call
    sent = []
    sent << notify_requester
    if ipc_notification?
      sent << notify_committee
      actor_recipients.each { |actor| sent << notify_actor(actor) unless committee_members.include?(actor) }
    else
      actor_recipients.each { |actor| sent << notify_actor(actor) }
    end

    sent.any?
  end

  private

  def notify_requester
    recipient_email = email_for(requester)
    return false if recipient_email.blank?

    deliver_notification('requester update') do
      PurchaseRequestMailer.requester_state_update(
        @purchase_request,
        requester,
        recipient_email,
        @action_description
      ).deliver_later
    end
  end

  public

  def notify_requester_to_accept_supplier_items(fulfillment)
    recipient_email = email_for(requester)
    return false if recipient_email.blank?

    deliver_notification('supplier item acceptance request') do
      PurchaseRequestMailer.review_required(
        @purchase_request,
        requester,
        requester,
        recipient_email,
        current_state: 'Pending Item Acceptance',
        supplier_fulfillment_id: fulfillment.id
      ).deliver_later
    end
  end

  def notify_supplier_fulfillment_transition(fulfillment)
    current_state = supplier_fulfillment_state_name(fulfillment)
    actors = supplier_fulfillment_actor_recipients(fulfillment)
    requester_is_an_actor = actors.any? { |actor| actor.employee_id == requester&.employee_id }
    sent = []
    # An actor who is also the requester receives the action-required message instead of two emails.
    sent << notify_requester_for_supplier_fulfillment(fulfillment, current_state) unless requester_is_an_actor

    actors.each do |actor|
      sent << notify_actor(actor, current_state:, supplier_fulfillment_id: fulfillment.id)
    end

    sent.any?
  end

  private

  def notify_actor(actor, current_state: @purchase_request.current_state, supplier_fulfillment_id: nil)
    sent = [notify_actor_recipient(actor, current_state:, supplier_fulfillment_id:)]
    return sent.any? unless actor.active_leave?

    stand_in = actor.active_leave_stand_in
    return sent.any? unless stand_in && stand_in.employee_id != actor.employee_id

    sent << notify_actor_recipient(stand_in, stand_in_for: actor, current_state:, supplier_fulfillment_id:)
    sent.any?
  end

  def notify_actor_recipient(recipient, stand_in_for: nil, current_state: @purchase_request.current_state,
                             supplier_fulfillment_id: nil)
    recipient_email = email_for(recipient)
    return false if recipient_email.blank?

    deliver_notification("actor update for employee ##{recipient.employee_id}") do
      PurchaseRequestMailer.review_required(
        @purchase_request,
        requester,
        recipient,
        recipient_email,
        committee_meeting: committee_meeting,
        stand_in_for:,
        current_state:,
        supplier_fulfillment_id:
      ).deliver_later
    end
  end

  def notify_committee
    recipient = committee_chair || committee_members.find { |member| email_for(member).present? }
    recipient_email = email_for(recipient)
    return false if recipient_email.blank?

    cc_emails = committee_members.filter_map { |member| email_for(member) }
                                .excluding(recipient_email)
                                .uniq

    deliver_notification("IPC committee update for employee ##{recipient.employee_id}") do
      PurchaseRequestMailer.review_required(
        @purchase_request,
        requester,
        recipient,
        recipient_email,
        committee_meeting: committee_meeting,
        cc_emails: cc_emails
      ).deliver_later
    end
  end

  def deliver_notification(label)
    yield
    true
  rescue StandardError => e
    Rails.logger.error(
      "Purchase request #{label} notification failed for ##{@purchase_request.requisition_id}: #{e.message}"
    )
    false
  end

  def requester
    @requester ||= Employee.find_by(employee_id: @purchase_request.initiated_by)
  end

  def notify_requester_for_supplier_fulfillment(fulfillment, current_state)
    recipient_email = email_for(requester)
    return false if recipient_email.blank?

    deliver_notification('supplier fulfillment requester update') do
      PurchaseRequestMailer.requester_state_update(
        @purchase_request,
        requester,
        recipient_email,
        @action_description,
        current_state:,
        supplier_fulfillment_id: fulfillment.id
      ).deliver_later
    end
  end

  def supplier_fulfillment_actor_recipients(fulfillment)
    return [requester].compact if fulfillment.pending_item_acceptance?

    state_name = supplier_fulfillment_state_name(fulfillment)
    designation_ids = WorkflowStateActor.where(
      workflow_state_id: WorkflowState.find_by(state: state_name)&.workflow_state_id
    ).pluck(:employee_designation_id)
    return [] if designation_ids.empty?

    Employee.joins(:employee_designations)
            .where(still_employed: true, employee_designations: { designation_id: designation_ids, end_date: nil })
            .distinct
  end

  def supplier_fulfillment_state_name(fulfillment)
    SupplierFulfillment::LPO_WORKFLOW_STATES[fulfillment.status] ||
      SupplierFulfillment::PAYMENT_WORKFLOW_STATES[fulfillment.status] ||
      {
        'pending_delivery_confirmation' => 'Pending Delivery Confirmation',
        'pending_item_acceptance' => 'Pending Item Acceptance'
      }[fulfillment.status] || fulfillment.status.humanize
  end

  def actor_recipients
    @actor_recipients ||= begin
      transitions = WorkflowStateTransition.where(workflow_state_id: @purchase_request.workflow_state_id).to_a
      recipients = []
      recipients << requester if transitions.any?(&:by_owner?)
      recipients.concat(supervisors) if transitions.any?(&:by_supervisor?)
      recipients.concat(designated_actors) if transitions.any? { |transition| !transition.by_owner? && !transition.by_supervisor? }

      recipients.compact.uniq(&:employee_id)
    end
  end

  def supervisors
    Supervision.where(
      supervisee: @purchase_request.initiated_by,
      ended_on: nil,
      is_terminated: false
    ).includes(:supervisor_employee).filter_map(&:supervisor_employee)
  end

  def designated_actors
    designation_ids = WorkflowStateActor.where(workflow_state_id: @purchase_request.workflow_state_id)
                                         .pluck(:employee_designation_id)
    return [] if designation_ids.empty?

    Employee.joins(:employee_designations)
            .where(still_employed: true, employee_designations: { designation_id: designation_ids, end_date: nil })
            .distinct
  end

  def committee_members
    active_committee_memberships.map(&:employee)
  end

  def committee_chair
    active_committee_memberships.find { |membership| membership.role.casecmp?('chair') }&.employee
  end

  def active_committee_memberships
    return [] unless committee_meeting

    @active_committee_memberships ||= committee_meeting.committee.active_memberships.includes(:employee).to_a
  end

  def ipc_notification?
    @purchase_request.ipc_workflow_state? && committee_meeting.present?
  end

  def committee_meeting
    return unless @purchase_request.ipc_workflow_state?

    @committee_meeting ||= @purchase_request.committee_meetings.scheduled.order(scheduled_on: :desc).first
  end

  def email_for(employee)
    person = employee&.person
    person&.official_email.presence || person&.email_address
  end
end
