import SwiftUI
import SwiftData

struct BudgetsListSheet: View {
  @Query(sort: \BudgetModel.startDate) private var budgets: [BudgetModel]
  @EnvironmentObject private var currentDate: CurrentDate
  @EnvironmentObject private var selection: SelectionState
  @Environment(\.modelContext) private var modelContext
  @Environment(\.dismiss) private var dismiss
  
  @State private var editingBudget: BudgetModel??
  
  private var primaryBudget: BudgetModel? {
    PrimaryBudgetManager.currentPrimary(in: modelContext)
  }
  
  private var nonPrimaryBudgets: [BudgetModel] {
    guard let primary = primaryBudget else { return budgets }
    return budgets.filter { $0.uuid != primary.uuid }
  }
  
  private var activeBudgets: [BudgetModel] {
    nonPrimaryBudgets
      .active(on: currentDate.value.calendarDate)
      .sortedByNewest
  }
  
  private var upcomingBudgets: [BudgetModel] {
    nonPrimaryBudgets
      .upcoming(on: currentDate.value.calendarDate)
      .sortedByNewest
  }
  
  private var pastBudgets: [BudgetModel] {
    nonPrimaryBudgets
      .past(on: currentDate.value.calendarDate)
      .sortedByNewest
  }
  
  var body: some View {
    NavigationStack {
      List {
        if let primary = primaryBudget,
           primary.firstDay <= currentDate.value.calendarDate {
          PrimaryBudgetSection(budget: primary, onTap: selectBudget)
        }
        
        budgetsSection("Current budgets", activeBudgets)
        budgetsSection("Upcoming budgets", upcomingBudgets)
        budgetsSection("Past budgets", pastBudgets)
      }
      .toolbar {
        ToolbarItemGroup(placement: .navigationBarTrailing) {
          Button(action: onAddBudget) {
            Image(systemName: "plus")
          }
        }
      }
      .navigationTitle("Budgets")
      .navigationBarTitleDisplayMode(.inline)
    }
    .sheet(item: $editingBudget) { _ in
      EditBudget(budget: $editingBudget)
    }
  }
  
  private func budgetsSection(
    _ title: String, _ budgets: [BudgetModel]
  ) -> some View {
    guard !budgets.isEmpty else { return AnyView(EmptyView()) }
    
    let limited = Array(budgets.sortedByNewest.prefix(3))
    let hasMore = budgets.count > 3
    
    return AnyView(
      Section {
        ForEach(limited) { budget in
          Button {
            selectBudget(budget)
          } label: {
            BudgetListItem(item: budget)
          }
          .buttonStyle(.plain)
        }
        if hasMore {
          NavigationLink {
            BudgetsList(
              title: title,
              budgets: budgets.sortedByNewest,
              onSelect: selectBudget)
          } label: {
            Text("View all")
          }
        }
      } header: {
        Text(title)
      }
    )
  }
  
  private func selectBudget(_ budget: BudgetModel) {
    selection.pending = budget
    dismiss()
  }
  
  private func onAddBudget() {
    editingBudget = .some(nil)
  }
}

// MARK: Primary budget section -

private struct PrimaryBudgetSection: View {
  let budget: BudgetModel
  let onTap: (BudgetModel) -> Void
  
  @EnvironmentObject private var currentDate: CurrentDate
  
  private var info: BudgetProgressInfo {
    .init(budget: budget, date: currentDate.value.calendarDate)
  }
  
  var body: some View {
    Section {
      Button {
        onTap(budget)
      } label: {
        HStack(spacing: 12) {
          Image(systemName: "star.fill")
            .foregroundStyle(.yellow)
          
          VStack(alignment: .leading, spacing: 4) {
            HStack {
              Text(budget.name).font(.headline)
              Spacer()
              Text(info.isActive ? "Today" : "Summary").font(.caption).foregroundStyle(.secondary)
            }
            
            AmountText(
              amount: info.currentAllowance,
              wholePartFont: .title2
            )
            .bold()
            .foregroundStyle(info.currentAllowance < 0 ? .red : .green)
          }
        }
      }
      .buttonStyle(.plain)
    } header: {
      Label("Primary budget", systemImage: "star.fill")
    }
  }
}

// MARK: Filtering and sorting budgets -

private extension Array where Element == BudgetModel {
  func active(on today: CalendarDate) -> [BudgetModel] {
    filter { ($0.firstDay ... $0.lastDay).contains(today) }
  }
  
  func upcoming(on today: CalendarDate) -> [BudgetModel] {
    filter { $0.firstDay > today }
  }
  
  func past(on today: CalendarDate) -> [BudgetModel] {
    filter { $0.lastDay < today }
  }
  
  var sortedByNewest: [BudgetModel] {
    sorted { $0.startDate > $1.startDate }
  }
}
