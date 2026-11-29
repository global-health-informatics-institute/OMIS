import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["supplierSelect", "quotationCost", "summary", "unselectedMessage"]

  connect() {
    this.supplierSelectTargets.forEach((select) => this.highlightSelectedSupplier(select))
  }

  highlight(event) {
    this.highlightSelectedSupplier(event.target)
  }

  preview() {
    const selections = new Map()
    let unselectedCount = 0

    this.supplierSelectTargets.forEach((select) => {
      if (!select.value) {
        unselectedCount += 1
        return
      }

      const supplierName = select.selectedOptions[0].text
      selections.set(supplierName, (selections.get(supplierName) || 0) + 1)
    })

    this.summaryTarget.replaceChildren()
    selections.forEach((itemCount, supplierName) => {
      const entry = document.createElement("li")
      entry.className = "list-group-item d-flex justify-content-between align-items-center"
      entry.textContent = supplierName

      const count = document.createElement("span")
      count.className = "badge text-bg-success rounded-pill"
      count.textContent = `${itemCount} ${itemCount === 1 ? "item" : "items"}`
      entry.append(count)
      this.summaryTarget.append(entry)
    })

    this.unselectedMessageTarget.classList.toggle("d-none", unselectedCount === 0)
    this.unselectedMessageTarget.textContent = `${unselectedCount} ${unselectedCount === 1 ? "item is" : "items are"} not selected yet.`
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
