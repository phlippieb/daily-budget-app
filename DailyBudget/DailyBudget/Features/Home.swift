import SwiftUI
import SwiftData

struct Home: View {
  @Query(sort: \BudgetModel.startDate) private var budgets: [BudgetModel]
  
  @EnvironmentObject private var currentDate: CurrentDate
  @EnvironmentObject private var whatsNew: WhatsNewController
  @EnvironmentObject private var navigation: NavigationState
  @Environment(\.modelContext) private var modelContext
  
  @State private var editingBudget: BudgetModel??
  @State private var didAutoNavigate = false
  @State private var showingSettings = false
  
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
    NavigationStack(path: $navigation.viewingBudget) {
      Group {
        if budgets.isEmpty {
          Button("Add a budget") {
            onAddBudget()
          }
        } else {
          List {
            if whatsNew.shouldDisplay {
              WhatsNew()
            }
            
            if let primary = primaryBudget, primary.firstDay <= currentDate.value.calendarDate {
              PrimaryBudgetSection(budget: primary)
            }
            
            budgetsSection("Current budgets", activeBudgets)
            budgetsSection("Upcoming budgets", upcomingBudgets)
            budgetsSection("Past budgets", pastBudgets)
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      
      .navigationTitle("Budgets")
      .navigationBarTitleDisplayMode(.inline)
      
      .toolbar {
        ToolbarItemGroup(placement: .topBarLeading) {
          Button(action: { showingSettings = true }) {
            Image(systemName: "gearshape")
          }
        }
        ToolbarItemGroup(placement: .navigationBarTrailing) {
          Button(action: onAddBudget) {
            Image(systemName: "plus")
          }
        }
      }
      
      .sheet(item: $editingBudget) { _ in
        EditBudget(budget: $editingBudget)
      }
      
      .sheet(isPresented: $showingSettings) {
        Settings()
      }
      
      // MARK: Navigation
      .navigationDestination(for: BudgetModel.self) {
        ViewBudget(budget: $0)
      }
      
      // MARK: Auto-nav to primary or single active budget
      .onAppear {
        guard navigation.viewingBudget.isEmpty, !didAutoNavigate else { return }
        didAutoNavigate = true
        
        if let primary = primaryBudget {
          navigation.viewingBudget = [primary]
        } else if activeBudgets.count == 1 {
          navigation.viewingBudget = [activeBudgets[0]]
        }
      }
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
          BudgetListItem(item: budget)
            .overlay {
              NavigationLink(value: budget, label: {}).opacity(0)
            }
        }
        if hasMore {
          NavigationLink {
            BudgetsList(title: title, budgets: budgets.sortedByNewest)
          } label: {
            Text("View all")
          }
        }
      } header: {
        Text(title)
      }
    )
  }
}

// MARK: Primary budget section -

private struct PrimaryBudgetSection: View {
  let budget: BudgetModel
  
  @EnvironmentObject private var currentDate: CurrentDate
  
  private var info: BudgetProgressInfo {
    .init(budget: budget, date: currentDate.value.calendarDate)
  }
  
  var body: some View {
    Section {
      NavigationLink(value: budget) {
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
    } header: {
      Label("Primary budget", systemImage: "star.fill")
    }
  }
}

// MARK: Actions -
private extension Home {
  func onAddBudget() {
    editingBudget = .some(nil)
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

// MARK: Preview -

#Preview {
  enum PreviewVariants {
    case singleBudget, multipleBudgets, empty
  }
  let variant = PreviewVariants.multipleBudgets
  
  let config = ModelConfiguration(isStoredInMemoryOnly: true)
  let container = try! ModelContainer(for: BudgetModel.self, configurations: config)
  
  switch variant {
  case .singleBudget:
    container.mainContext.insert(BudgetModel(
      name: "Current",
      notes: "",
      amount: 100,
      startDate: Date.now.addingTimeInterval(300).calendarDate.adding(days: -1).date,
      endDate: Date.now.addingTimeInterval(300),
      expenses: []))
  case .multipleBudgets:
    container.mainContext.insert(BudgetModel(
      name: "Current",
      notes: "",
      amount: 100,
      firstDay: .today,
      lastDay: .today.adding(days: 30),
      expenses: []))
    container.mainContext.insert(BudgetModel(
      name: "Upcoming",
      notes: "",
      amount: 100,
      firstDay: .today.adding(days: 31),
      lastDay: .today.adding(days: 61),
      expenses: []))
    
    for _ in 0 ... 5 {
      container.mainContext.insert(BudgetModel(
        name: "Past",
        notes: "",
        amount: 100,
        firstDay: .today.adding(days: -61),
        lastDay: .today.adding(days: -31),
        expenses: [
          ExpenseModel(name: "", notes: "", amount: 400, date: .now)
        ]))
    }
  case .empty:
    break
  }
  
  return Home()
    .modelContainer(container)
    .environmentObject(CurrentDate())
    .environmentObject(WhatsNewController())
    .environmentObject(NavigationState())
}
