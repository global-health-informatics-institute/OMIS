# frozen_string_literal: true

# A supplier that may submit quotations for one or more requisition items.
class Supplier < ApplicationRecord
  belongs_to :purchase_request, class_name: 'PurchaseRequest', foreign_key: :requisition_id,
                                primary_key: :requisition_id

  has_many :requisition_item_quotations, dependent: :restrict_with_error
  has_many :requisition_supplier_charges, dependent: :delete_all
  has_many :supplier_fulfillments, dependent: :restrict_with_error

  validates :name, presence: true
  validates :mobile_number, presence: true
  validates :mobile_number, format: { with: /\A\d{7,10}\z/, message: 'must be a valid phone number' }
  validates :email,
            presence: true,
            format: { with: URI::MailTo::EMAIL_REGEXP },
            uniqueness: { scope: :requisition_id, case_sensitive: false }

  default_scope { where(voided: false) }
end
