import Foundation

struct ViewModelProvider {
  let displayedBudget: BudgetEntry.DisplayedBudget
  var budgets: () -> [BudgetModel]
  
  var viewModel: BudgetSummaryViewModel? {
    let allBudgets = budgets()
    
    switch displayedBudget {
    case .noneSelected:
      return primaryBudgetViewModel(from: allBudgets)
    case .placeholder:
      return .placeholder
    case .model(let id):
      guard let budget = allBudgets.first(where: { $0.uuid == id }) else { return nil }
      return BudgetProgressInfo(budget: budget, date: .today).summaryViewModel
    }
  }
  
  private func primaryBudgetViewModel(from allBudgets: [BudgetModel]) -> BudgetSummaryViewModel? {
    let shared = UserDefaults(suiteName: "dev.phlippieb.dailbudgetapp")
    guard
      let uuidString = shared?.string(forKey: "primary_budget_uuid"),
      let uuid = UUID(uuidString: uuidString),
      let primary = allBudgets.first(where: { $0.uuid == uuid })
    else {
      return nil
    }
    return BudgetProgressInfo(budget: primary, date: .today).summaryViewModel
  }
}

private extension BudgetSummaryViewModel {
  static let placeholder = BudgetSummaryViewModel(
    accentColor: .green,
    backgroundAccentColor: .green,
    dateSummary: "Day 1 of 30",
    isActive: true,
    status: nil,
    name: "My Budget",
    notes: "",
    primaryAmountTitle: "Available today",
    primaryAmount: 199,
    secondaryAmountTitle: "Spent today",
    secondaryAmount: 21,
    secondaryAmountOf: 220,
    tip: nil)
}
