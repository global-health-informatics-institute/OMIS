# frozen_string_literal: true

# A supplier-level charge, such as withholding tax, applied to a supplier for one purchase request.
class RequisitionSupplierCharge < ApplicationRecord
  belongs_to :supplier
  belongs_to :charge, -> { unscope(where: :voided) }

  validates :charge_id, uniqueness: { scope: :supplier_id }
  validates :charge_value, numericality: { greater_than_or_equal_to: 0 }

  before_validation :snapshot_charge_value, on: :create

  private

  def snapshot_charge_value
    self.charge_value ||= charge&.value
  end
end
