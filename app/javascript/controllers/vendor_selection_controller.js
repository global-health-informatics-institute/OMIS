import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["supplierSelect", "quotationCost"]

  connect() {
    this.supplierSelectTargets.forEach((select) => this.highlightSelectedSupplier(select))
  }

  highlight(event) {
    this.highlightSelectedSupplier(event.target)
  }

  highlightSelectedSupplier(select) {
    const { itemId } = select.dataset

    this.quotationCostTargets
      .filter((cost) => cost.dataset.itemId === itemId)
      .forEach((cost) => {
        const selected = cost.dataset.supplierId === select.value
        cost.classList.toggle("bg-success", selected)
        cost.classList.toggle("bg-opacity-50", selected)
        cost.classList.toggle("text-dark", selected)
        cost.classList.toggle("fw-semibold", selected)
      })
  }
}
