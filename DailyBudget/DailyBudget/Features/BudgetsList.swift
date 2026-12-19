import SwiftUI

struct BudgetsList: View {
  let title: String
  let budgets: [BudgetModel]
  let onSelect: (BudgetModel) -> Void
  
  var budgetsByYear: [(String, [BudgetModel])] {
    Dictionary(grouping: budgets) { budget in
      Calendar.current.component(.year, from: budget.startDate)
    }
    .sorted { $0.0 > $1.0 }
    .map { (String($0.0), $0.1) }
  }
  
  var body: some View {
    List {
      ForEach(budgetsByYear, id: \.0) { (year, budgets) in
        Section(year) {
          ForEach(budgets) { budget in
            Button {
              onSelect(budget)
            } label: {
              BudgetListItem(item: budget)
            }
            .buttonStyle(.plain)
          }
        }
      }
    }
    .navigationTitle(title)
    .navigationBarTitleDisplayMode(.inline)
  }
}
