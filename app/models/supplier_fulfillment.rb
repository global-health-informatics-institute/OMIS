# frozen_string_literal: true

# Tracks delivery, acceptance, and payment approval independently for one supplier.
class SupplierFulfillment < ApplicationRecord
  STATUSES = %w[
    pending_lpo_request_submission
    pending_lpo_review_finance
    pending_lpo_review_ed
    pending_delivery_confirmation
    pending_item_acceptance
    pending_payment_request
    pending_payment_request_review_finance
    pending_payment_request_review_ed
    completed
    payment_terminated
    delivery_failed
    lpo_declined
  ].freeze

  LPO_WORKFLOW_STATES = {
    'pending_lpo_request_submission' => 'Pending LPO Request Submission',
    'pending_lpo_review_finance' => 'Pending LPO Review - Finance Team',
    'pending_lpo_review_ed' => 'Pending LPO Review - ED'
  }.freeze

  PAYMENT_WORKFLOW_STATES = {
    'pending_payment_request' => 'Pending Payment Request',
    'pending_payment_request_review_finance' => 'Pending Payment Request Review - Finance Team',
    'pending_payment_request_review_ed' => 'Pending Payment Request Review (Payment Voucher) - ED'
  }.freeze

  belongs_to :purchase_request,
             class_name: 'PurchaseRequest',
             foreign_key: :requisition_id,
             primary_key: :requisition_id
  belongs_to :supplier
  belongs_to :payment_request_preparer, class_name: 'Employee', foreign_key: :payment_request_prepared_by, optional: true
  belongs_to :payment_request_finance_approver, class_name: 'Employee', foreign_key: :payment_request_finance_approved_by, optional: true
  belongs_to :payment_request_ed_approver, class_name: 'Employee', foreign_key: :payment_request_ed_approved_by, optional: true

  validates :supplier_id, uniqueness: { scope: :requisition_id }
  validates :status, inclusion: { in: STATUSES }

  def pending_delivery_confirmation? = status == 'pending_delivery_confirmation'
  def pending_lpo_request_submission? = status == 'pending_lpo_request_submission'
  def pending_lpo_review_finance? = status == 'pending_lpo_review_finance'
  def pending_lpo_review_ed? = status == 'pending_lpo_review_ed'
  def pending_item_acceptance? = status == 'pending_item_acceptance'
  def pending_payment_request? = status == 'pending_payment_request'
  def pending_payment_request_review_finance? = status == 'pending_payment_request_review_finance'
  def pending_payment_request_review_ed? = status == 'pending_payment_request_review_ed'
  def completed? = status == 'completed'

  def payment_action
    {
      'pending_payment_request' => 'Prepare Payment Request',
      'pending_payment_request_review_finance' => 'Approve Payment Request',
      'pending_payment_request_review_ed' => 'Approve Payment Request'
    }[status]
  end

  def payment_action_available_to?(user)
    action_available_to_state?(user, PAYMENT_WORKFLOW_STATES[status])
  end

  def lpo_action_available_to?(user)
    action_available_to_state?(user, LPO_WORKFLOW_STATES[status])
  end

  private

  def action_available_to_state?(user, state_name)
    employee = user&.employee
    return false unless state_name && employee

    designation_ids = WorkflowStateActor.where(
      workflow_state_id: WorkflowState.find_by(state: state_name)&.workflow_state_id
    ).pluck(:employee_designation_id)
    acting_employees = [employee, *employee.active_leave_stand_ins].uniq(&:employee_id)

    acting_employees.any? do |actor|
      actor.current_designations.where(designation_id: designation_ids).exists?
    end
  end
end
