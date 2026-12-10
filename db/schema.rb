# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.0].define(version: 2026_12_11_090000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "affiliations", primary_key: "affliation_id", force: :cascade do |t|
    t.integer "employee_id", null: false
    t.integer "department_id", null: false
    t.date "started_on", null: false
    t.date "ended_on"
    t.boolean "is_terminated", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "asset_categories", force: :cascade do |t|
    t.string "category", null: false
    t.text "description"
    t.boolean "voided", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "assets", primary_key: "asset_id", force: :cascade do |t|
    t.integer "asset_category_id", null: false
    t.string "tag_id", null: false
    t.string "description", null: false
    t.string "make"
    t.string "model"
    t.string "serial_number"
    t.string "location", null: false
    t.float "value", null: false
    t.string "status", null: false
    t.string "disposal_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "branches", primary_key: "branch_id", force: :cascade do |t|
    t.string "branch_name", null: false
    t.string "country", null: false
    t.string "city", null: false
    t.string "location", null: false
    t.integer "created_by"
    t.integer "closed_by"
    t.boolean "is_open", default: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "budget_lines", force: :cascade do |t|
    t.string "budget_line_ref", null: false
    t.boolean "voided", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "category"
  end

  create_table "charges", force: :cascade do |t|
    t.string "name", null: false
    t.string "value_type", default: "rate", null: false
    t.integer "global_property_id", null: false
    t.boolean "applies_to_item", default: true, null: false
    t.boolean "applies_to_supplier", default: false, null: false
    t.boolean "voided", default: false, null: false
    t.string "void_reason"
    t.datetime "date_voided"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["global_property_id"], name: "index_charges_on_global_property_id"
    t.index ["name"], name: "index_charges_on_name", unique: true
  end

  create_table "committee_meetings", primary_key: "committee_meeting_id", force: :cascade do |t|
    t.integer "requisition_id", null: false
    t.integer "committee_id", null: false
    t.datetime "scheduled_on", null: false
    t.integer "scheduled_by", null: false
    t.string "status", default: "Scheduled", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["requisition_id", "status"], name: "index_committee_meetings_on_requisition_id_and_status"
  end

  create_table "committee_memberships", primary_key: "committee_membership_id", force: :cascade do |t|
    t.integer "employee_id", null: false
    t.integer "committee_id", null: false
    t.string "role", null: false
    t.date "started_on", null: false
    t.date "ended_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "committees", primary_key: "committee_id", force: :cascade do |t|
    t.string "name", null: false
    t.string "short_name", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "departments", primary_key: "department_id", force: :cascade do |t|
    t.integer "branch_id", null: false
    t.string "department_name", null: false
    t.boolean "is_active", default: true
    t.integer "created_by"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "designation_workflow_state_actions", force: :cascade do |t|
    t.integer "workflow_state_id", null: false
    t.integer "designation_id", null: false
    t.boolean "voided", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "designations", primary_key: "designation_id", force: :cascade do |t|
    t.integer "department_id", null: false
    t.string "designated_role", null: false
    t.boolean "is_active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "document_sequences", force: :cascade do |t|
    t.string "document_type", null: false
    t.integer "last_number", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["document_type"], name: "index_document_sequences_on_document_type", unique: true
  end

  create_table "donor_projects", force: :cascade do |t|
    t.bigint "donor_id", null: false
    t.bigint "project_id", null: false
    t.boolean "voided", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["donor_id"], name: "index_donor_projects_on_donor_id"
    t.index ["project_id"], name: "index_donor_projects_on_project_id"
  end

  create_table "donors", force: :cascade do |t|
    t.integer "donor_id"
    t.string "name"
    t.string "short_name"
    t.text "description"
    t.boolean "voided", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "employee_designations", primary_key: "employee_designation_id", force: :cascade do |t|
    t.integer "employee_id", null: false
    t.integer "designation_id", null: false
    t.date "start_date", null: false
    t.date "end_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "employees", primary_key: "employee_id", force: :cascade do |t|
    t.integer "person_id", null: false
    t.date "employment_date", null: false
    t.boolean "still_employed", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "departure_date"
    t.date "#<ActiveRecord::ConnectionAdapters::PostgreSQL::TableDefinition"
  end

  create_table "global_properties", primary_key: "property_id", force: :cascade do |t|
    t.string "property"
    t.string "property_value"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "initial_states", primary_key: "initial_state_id", force: :cascade do |t|
    t.integer "workflow_process_id"
    t.integer "workflow_state_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "inventory_item_categories", primary_key: "inventory_item_category_id", force: :cascade do |t|
    t.string "category", null: false
    t.boolean "voided", default: false, null: false
    t.integer "created_by", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "inventory_item_issues", force: :cascade do |t|
    t.integer "requisition_id", null: false
    t.integer "inventory_item_id", null: false
    t.decimal "quantity_issued", default: "0.0", null: false
    t.date "issue_date", null: false
    t.integer "issued_by", null: false
    t.integer "issued_to", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "inventory_item_thresholds", primary_key: "inventory_item_threshold_id", force: :cascade do |t|
    t.integer "inventory_item_id", null: false
    t.decimal "minimum_quantity", default: "0.0"
    t.decimal "maximum_quantity", default: "0.0"
    t.boolean "voided", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "inventory_item_types", primary_key: "inventory_item_type_id", force: :cascade do |t|
    t.integer "inventory_item_category_id", null: false
    t.string "item_name", null: false
    t.string "manufacturer", null: false
    t.integer "created_by", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "inventory_items", primary_key: "inventory_item_id", force: :cascade do |t|
    t.integer "item_type_id", null: false
    t.integer "quantity", default: 0, null: false
    t.integer "quantity_used", default: 0, null: false
    t.string "supplier", null: false
    t.decimal "unit_price", precision: 10, scale: 2
    t.string "storage_location"
    t.integer "created_by", null: false
    t.integer "voided_by"
    t.boolean "voided", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "leave_requests", primary_key: "leave_request_id", force: :cascade do |t|
    t.string "leave_type", null: false
    t.integer "employee_id", null: false
    t.datetime "start_on", null: false
    t.datetime "end_on", null: false
    t.integer "stand_in", null: false
    t.integer "reviewed_by"
    t.datetime "reviewed_on"
    t.integer "approved_by"
    t.datetime "approved_on"
    t.integer "status", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "leave_summaries", primary_key: "leave_summary_id", force: :cascade do |t|
    t.string "leave_type", null: false
    t.integer "employee_id", null: false
    t.float "leave_days_total", null: false
    t.float "leave_days_balance", null: false
    t.integer "financial_year", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "logs", force: :cascade do |t|
    t.string "loggable_type", null: false
    t.bigint "loggable_id", null: false
    t.integer "prev_state"
    t.integer "next_state"
    t.integer "transition"
    t.integer "transition_by"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["loggable_type", "loggable_id"], name: "index_logs_on_loggable"
    t.index ["transition"], name: "index_logs_on_transition"
    t.index ["transition_by"], name: "index_logs_on_transition_by"
  end

  create_table "people", primary_key: "person_id", force: :cascade do |t|
    t.string "first_name", null: false
    t.string "middle_name"
    t.string "last_name", null: false
    t.date "birth_date", null: false
    t.string "gender", null: false
    t.string "marital_status", null: false
    t.string "primary_phone"
    t.string "alt_phone"
    t.string "email_address"
    t.string "official_email"
    t.string "postal_address"
    t.string "residential_address"
    t.string "landmark"
    t.boolean "voided", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "petty_cash_comments", force: :cascade do |t|
    t.text "comment"
    t.decimal "used_amount", precision: 10, scale: 2
    t.bigint "requisition_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "project_task_assignments", primary_key: "project_task_assignment_id", force: :cascade do |t|
    t.integer "project_task_id", null: false
    t.integer "assigned_to", null: false
    t.boolean "revoked", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "project_tasks", primary_key: "project_task_id", force: :cascade do |t|
    t.integer "project_id", null: false
    t.string "task_description", null: false
    t.decimal "estimated_duration"
    t.datetime "deadline"
    t.string "task_status", default: "Open"
    t.integer "performed_by"
    t.boolean "voided", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "reference"
  end

  create_table "project_teams", primary_key: "project_team_id", force: :cascade do |t|
    t.integer "project_id", null: false
    t.integer "employee_id", null: false
    t.float "allocated_effort", default: 0.0
    t.date "start_date", null: false
    t.date "end_date"
    t.boolean "voided", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "projects", primary_key: "project_id", force: :cascade do |t|
    t.string "project_name", null: false
    t.string "short_name"
    t.string "project_description", null: false
    t.integer "manager", null: false
    t.integer "created_by"
    t.integer "closed_by"
    t.boolean "is_active", default: true, null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "purchase_request_details", force: :cascade do |t|
    t.integer "requisition_id", null: false
    t.string "vendor_name"
    t.integer "department_id"
    t.boolean "voided", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "item_name"
    t.datetime "reviewed_on"
    t.datetime "approved_on"
    t.decimal "unit_price", precision: 12, scale: 2
    t.boolean "attracts_levy"
    t.boolean "attracts_vat"
    t.string "vendor_mobile_number"
    t.string "vendor_email"
    t.integer "lpo_prepared_by"
    t.datetime "lpo_prepared_on"
    t.integer "lpo_finance_approved_by"
    t.datetime "lpo_finance_approved_on"
    t.integer "lpo_ed_approved_by"
    t.datetime "lpo_ed_approved_on"
    t.integer "payment_request_prepared_by"
    t.datetime "payment_request_prepared_on"
    t.integer "payment_request_finance_approved_by"
    t.datetime "payment_request_finance_approved_on"
    t.integer "payment_request_ed_approved_by"
    t.datetime "payment_request_ed_approved_on"
    t.integer "payment_voucher_prepared_by"
    t.datetime "payment_voucher_prepared_on"
    t.integer "payment_voucher_finance_approved_by"
    t.datetime "payment_voucher_finance_approved_on"
    t.integer "payment_voucher_ed_approved_by"
    t.datetime "payment_voucher_ed_approved_on"
    t.text "vendor_selection_reason"
  end

  create_table "report_statistics", primary_key: "statistic_id", force: :cascade do |t|
    t.date "period_start", null: false
    t.date "period_end", null: false
    t.string "period_label", null: false
    t.string "statistic_description", null: false
    t.decimal "statistic_value", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "requisition_budget_lines", force: :cascade do |t|
    t.integer "requisition_id", null: false
    t.bigint "budget_line_id", null: false
    t.boolean "voided"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "requisition_item_id"
    t.index ["budget_line_id"], name: "index_requisition_budget_lines_on_budget_line_id"
    t.index ["requisition_item_id"], name: "index_requisition_budget_lines_on_requisition_item_id"
  end

  create_table "requisition_donors", force: :cascade do |t|
    t.bigint "requisition_id", null: false
    t.bigint "donor_id", null: false
    t.boolean "voided", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["donor_id"], name: "index_requisition_donors_on_donor_id"
    t.index ["requisition_id"], name: "index_requisition_donors_on_requisition_id"
  end

  create_table "requisition_item_charges", force: :cascade do |t|
    t.integer "requisition_item_id", null: false
    t.bigint "charge_id", null: false
    t.decimal "charge_value", precision: 12, scale: 4, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["charge_id"], name: "index_requisition_item_charges_on_charge_id"
    t.index ["requisition_item_id", "charge_id"], name: "idx_req_item_charges_on_item_and_charge", unique: true
    t.index ["requisition_item_id"], name: "index_requisition_item_charges_on_requisition_item_id"
  end

  create_table "requisition_item_quotations", force: :cascade do |t|
    t.integer "requisition_item_id", null: false
    t.bigint "supplier_id", null: false
    t.decimal "unit_price", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "selected", default: false, null: false
    t.index ["requisition_item_id", "supplier_id"], name: "idx_item_quotations_on_item_and_supplier", unique: true
    t.index ["requisition_item_id"], name: "index_requisition_item_quotations_on_requisition_item_id"
    t.index ["supplier_id"], name: "index_requisition_item_quotations_on_supplier_id"
  end

  create_table "requisition_items", primary_key: "requisition_item_id", force: :cascade do |t|
    t.integer "requisition_id", null: false
    t.decimal "quantity"
    t.decimal "value"
    t.string "item_description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "item_name"
  end

  create_table "requisition_notes", force: :cascade do |t|
    t.integer "requisition_id", null: false
    t.integer "user_id", null: false
    t.text "note"
    t.boolean "voided", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "requisition_supplier_charges", force: :cascade do |t|
    t.bigint "supplier_id", null: false
    t.bigint "charge_id", null: false
    t.decimal "charge_value", precision: 12, scale: 4, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["charge_id"], name: "index_requisition_supplier_charges_on_charge_id"
    t.index ["supplier_id", "charge_id"], name: "index_requisition_supplier_charges_on_supplier_id_and_charge_id", unique: true
    t.index ["supplier_id"], name: "index_requisition_supplier_charges_on_supplier_id"
  end

  create_table "requisitions", primary_key: "requisition_id", force: :cascade do |t|
    t.string "purpose", null: false
    t.integer "initiated_by", null: false
    t.datetime "initiated_on", null: false
    t.string "requisition_type", null: false
    t.integer "reviewed_by"
    t.integer "approved_by"
    t.integer "workflow_state_id", null: false
    t.boolean "voided", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "project_id"
  end

  create_table "supervisions", primary_key: "supervision_id", force: :cascade do |t|
    t.integer "supervisor", null: false
    t.integer "supervisee", null: false
    t.date "started_on"
    t.date "ended_on"
    t.boolean "is_terminated", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "supplier_fulfillments", force: :cascade do |t|
    t.integer "requisition_id", null: false
    t.bigint "supplier_id", null: false
    t.string "status", default: "pending_delivery_confirmation", null: false
    t.datetime "delivered_on"
    t.datetime "accepted_on"
    t.datetime "payment_ready_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "payment_request_prepared_by"
    t.datetime "payment_request_prepared_on"
    t.integer "payment_request_finance_approved_by"
    t.datetime "payment_request_finance_approved_on"
    t.integer "payment_request_ed_approved_by"
    t.datetime "payment_request_ed_approved_on"
    t.datetime "completed_on"
    t.datetime "terminated_on"
    t.index ["requisition_id", "supplier_id"], name: "index_supplier_fulfillments_on_requisition_id_and_supplier_id", unique: true
    t.index ["requisition_id"], name: "index_supplier_fulfillments_on_requisition_id"
    t.index ["supplier_id"], name: "index_supplier_fulfillments_on_supplier_id"
  end

  create_table "suppliers", force: :cascade do |t|
    t.integer "requisition_id", null: false
    t.string "name", null: false
    t.string "mobile_number", null: false
    t.string "email", null: false
    t.boolean "voided", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "accepts_lpo"
    t.index ["requisition_id", "email"], name: "index_suppliers_on_requisition_id_and_email", unique: true
    t.index ["requisition_id"], name: "index_suppliers_on_requisition_id"
  end

  create_table "timesheet_tasks", force: :cascade do |t|
    t.integer "timesheet_id", null: false
    t.integer "project_id", null: false
    t.date "task_date", null: false
    t.string "description"
    t.decimal "duration"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "timesheets", primary_key: "timesheet_id", force: :cascade do |t|
    t.integer "employee_id", null: false
    t.date "timesheet_week", null: false
    t.datetime "submitted_on"
    t.integer "approved_by"
    t.datetime "approved_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "state"
  end

  create_table "token_logs", primary_key: "token_id", force: :cascade do |t|
    t.string "token", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "users", primary_key: "user_id", force: :cascade do |t|
    t.integer "employee_id", null: false
    t.string "username", null: false
    t.string "password_digest"
    t.string "password_confirmation"
    t.datetime "activated_at", precision: nil
    t.datetime "deactivated_at", precision: nil
    t.boolean "reset_needed", default: false, null: false
    t.boolean "activated", default: false
    t.datetime "last_login", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "workflow_processes", primary_key: "workflow_process_id", force: :cascade do |t|
    t.string "workflow", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "active", default: true
  end

  create_table "workflow_state_actions", force: :cascade do |t|
    t.integer "workflow_state_id", null: false
    t.string "state_action", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "workflow_state_actors", force: :cascade do |t|
    t.integer "workflow_state_id", null: false
    t.integer "employee_designation_id", null: false
    t.boolean "voided", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "workflow_state_transitioners", force: :cascade do |t|
    t.integer "workflow_state_transition"
    t.integer "stakeholder"
    t.date "start_date"
    t.date "end_date"
    t.boolean "voided"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "workflow_state_transitions", force: :cascade do |t|
    t.integer "workflow_state_id", null: false
    t.integer "next_state", null: false
    t.boolean "voided", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "action", null: false
    t.boolean "by_owner", default: false
    t.boolean "by_supervisor", default: false
  end

  create_table "workflow_states", primary_key: "workflow_state_id", force: :cascade do |t|
    t.integer "workflow_process_id"
    t.string "state", null: false
    t.string "description"
    t.boolean "voided", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  add_foreign_key "charges", "global_properties", primary_key: "property_id"
  add_foreign_key "committee_meetings", "committees", primary_key: "committee_id"
  add_foreign_key "committee_meetings", "employees", column: "scheduled_by", primary_key: "employee_id"
  add_foreign_key "committee_meetings", "requisitions", primary_key: "requisition_id"
  add_foreign_key "committee_memberships", "committees", primary_key: "committee_id"
  add_foreign_key "committee_memberships", "employees", primary_key: "employee_id"
  add_foreign_key "departments", "branches", primary_key: "branch_id"
  add_foreign_key "donor_projects", "donors"
  add_foreign_key "donor_projects", "projects", primary_key: "project_id"
  add_foreign_key "employees", "people", primary_key: "person_id"
  add_foreign_key "petty_cash_comments", "requisitions", primary_key: "requisition_id"
  add_foreign_key "purchase_request_details", "requisitions", primary_key: "requisition_id"
  add_foreign_key "requisition_budget_lines", "budget_lines"
  add_foreign_key "requisition_budget_lines", "requisition_items", primary_key: "requisition_item_id"
  add_foreign_key "requisition_budget_lines", "requisitions", primary_key: "requisition_id"
  add_foreign_key "requisition_donors", "donors"
  add_foreign_key "requisition_donors", "requisitions", primary_key: "requisition_id"
  add_foreign_key "requisition_item_charges", "charges"
  add_foreign_key "requisition_item_charges", "requisition_items", primary_key: "requisition_item_id"
  add_foreign_key "requisition_item_quotations", "requisition_items", primary_key: "requisition_item_id"
  add_foreign_key "requisition_item_quotations", "suppliers"
  add_foreign_key "requisition_supplier_charges", "charges"
  add_foreign_key "requisition_supplier_charges", "suppliers"
  add_foreign_key "supplier_fulfillments", "requisitions", primary_key: "requisition_id"
  add_foreign_key "supplier_fulfillments", "suppliers"
  add_foreign_key "suppliers", "requisitions", primary_key: "requisition_id"
end
