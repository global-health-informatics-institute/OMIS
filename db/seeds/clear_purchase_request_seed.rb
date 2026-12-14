# frozen_string_literal: true

# removes everything the old Purchase Request seed (db/seeds/workflow_processes.rb) created,
# then restarts the PK counters of those tables
# run with: bin/rails runner db/scripts/remove_workflow_seed.rb
# budget lines are not touched

workflow_name = 'Purchase Request'
committee_short_names = ['IPC'].freeze
global_property_names = %w[
  ipc.threshold
  levy.rate
  mra.rate
  lpo.validity.period.in.days
  lpo.payment.period.in.days
  office.address
].freeze

process_ids   = WorkflowProcess.where(workflow: workflow_name).pluck(:workflow_process_id)
state_ids     = WorkflowState.where(workflow_process_id: process_ids).pluck(:workflow_state_id)
committee_ids = Committee.where(short_name: committee_short_names).pluck(:committee_id)

# children first so foreign keys don't block the delete
scopes = [
  WorkflowStateActor.where(workflow_state_id: state_ids),
  WorkflowStateTransition.where(workflow_state_id: state_ids).or(WorkflowStateTransition.where(next_state: state_ids)),
  InitialState.where(workflow_process_id: process_ids),
  WorkflowState.where(workflow_state_id: state_ids),
  WorkflowProcess.where(workflow_process_id: process_ids),
  CommitteeMembership.where(committee_id: committee_ids),
  Committee.where(committee_id: committee_ids),
  GlobalProperty.where(property: global_property_names)
]

ActiveRecord::Base.transaction do
  scopes.each { |scope| puts "#{scope.klass.name}: deleted #{scope.delete_all}" }
end

# after the commit, because setval is not rolled back in Postgres:
# if a delete above had failed, the counters must not already be reset
# an emptied table restarts at 1, a table that still has other rows continues from max(id) + 1
scopes.each do |scope|
  ActiveRecord::Base.connection.reset_pk_sequence!(scope.klass.table_name)
  puts "#{scope.klass.table_name}: counter reset"
end