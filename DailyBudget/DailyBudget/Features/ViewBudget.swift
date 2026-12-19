import SwiftUI
import SwiftData

struct ViewBudget: View {
  let budget: BudgetModel
  @Binding var showingBudgetsList: Bool
  
  @EnvironmentObject private var currentDate: CurrentDate
  @Environment(\.modelContext) private var modelContext
  
  @State private var editingBudget: BudgetModel??
  @State private var editingExpense: ExpenseModel??
  @State private var showingTip = false
  @State private var isPrimary = false
  @State private var showingSettings = false
  
  private var info: BudgetProgressInfo {
    .init(budget: budget, date: currentDate.value.calendarDate)
  }
  
  var body: some View {
    List {
      Section(
        info.isActive ? "Today" : "Summary"
      ) {
        TodaySummary(viewModel: info.summaryViewModel)
      }
      
      if let tip = info.summaryViewModel.tip, showingTip {
        Tip(tip: tip)
      }
      
      Section("Recent expenses") {
        RecentExpenses(
          budget: budget,
          editingExpense: $editingExpense)
      }
      
      Section("Budget info") {
        BudgetInfo(budget: budget, editingBudget: $editingBudget)
      }
      
      if isPrimary {
        Section {
          LabeledContent("Status") {
            Label("Primary budget", systemImage: "star.fill")
              .foregroundStyle(.yellow)
          }
        }
      } else {
        Section {
          Button(action: onSetAsPrimary) {
            HStack {
              Image(systemName: "star")
              Text("Set as primary budget")
            }
          }
        }
      }
    }
    .headerProminence(.increased)
    
    .navigationTitle(info.budget.name)
    .navigationBarTitleDisplayMode(.inline)
    
    .toolbar {
      ToolbarItem(placement: .topBarLeading) {
        Button { showingBudgetsList = true } label: {
          Image(systemName: "list.bullet")
        }
      }
      ToolbarItem(placement: .topBarTrailing) {
        Button { showingSettings = true } label: {
          Image(systemName: "gearshape")
        }
      }
    }
    
    .onAppear {
      DispatchQueue.main
        .asyncAfter(deadline: .now() + 0.3) {
          showingTip = true
        }
      isPrimary = PrimaryBudgetManager.currentPrimary(in: modelContext)?.uuid == budget.uuid
    }
    
    .animation(
      .bouncy, value: (info.summaryViewModel.tip != nil && showingTip)
    )
    
    .sheet(item: $editingBudget, content: { _ in
      EditBudget(budget: $editingBudget)
    })
    
    .sheet(item: $editingExpense) { expense in
      EditExpense(
        expense: $editingExpense,
        associatedBudget: info.budget)
    }
    
    .sheet(isPresented: $showingSettings) {
      Settings()
    }
  }
  
  private func onSetAsPrimary() {
    PrimaryBudgetManager.setPrimary(budget)
    isPrimary = true
  }
}

// MARK: Summary section -
// For active budgets: today's amount; total spent amount
// For past budgets: over/under budget amount; total spent amount
// For future budgets: amount
private struct TodaySummary: View {
  let viewModel: BudgetSummaryViewModel
  
  var body: some View {
    VStack(alignment: .leading) {
      // MARK: Date and status
      HStack {
        Image(systemName: "calendar")
          .foregroundStyle(viewModel.isActive ? Color.label : .gray)
        Text(viewModel.dateSummary)
        
        if let status = viewModel.status {
          Spacer()
          Image(systemName: "flag")
            .foregroundStyle(.red)
          Text(status)
        }
      }
      .font(.subheadline)
      
      // MARK: Primary amount
      Text("")
      Text(viewModel.primaryAmountTitle).font(.headline)
      AmountText(
        amount: viewModel.primaryAmount, 
        wholePartFont: .system(
          size: UIFont.textStyleSize(.largeTitle) * 1.4))
        .foregroundStyle(viewModel.accentColor)
      
      // MARK: Secondary amount
      if let secondaryAmountTitle = viewModel.secondaryAmountTitle, let secondaryAmount = viewModel.secondaryAmount {
        Divider()
        Text("")
        Text(secondaryAmountTitle).font(.subheadline).bold()
        HStack(spacing: 0) {
          AmountText(amount: secondaryAmount).bold()
          
          if let secondaryAmountOf = viewModel.secondaryAmountOf {
            Text(" of ")
            AmountText(amount: secondaryAmountOf)
          }
        }
      }
    }
    
    .listRowBackground(
      LinearGradient(
        stops: [
          .init(color: .secondarySystemGroupedBackground, location: 0.4),
          .init(color: viewModel.backgroundAccentColor.opacity(0.15), location: 1),
        ],
        startPoint: UnitPoint.topLeading, endPoint: .bottomTrailing
      )
      .background(Color.secondarySystemGroupedBackground)
    )
  }
}

// MARK: Tip section -
struct Tip: View {
  let tip: BudgetSummaryTipViewModel
  
  var body: some View {
    HStack {
      Image(systemName: "lightbulb.max")
      
      Group {
        switch tip {
        case .availableTomorrow(let amount):
          VStack(alignment: .leading) {
            AmountText(amount: amount, fractionPartFont: .footnote).bold()
              .foregroundStyle(tip.accentColor)
            Text("available tomorrow")
              .font(.footnote)
          }
          
        case .breakEven(let days):
          VStack(alignment: .leading) {
            Text("\(days) days").bold().foregroundStyle(tip.accentColor)
            Text("to break even")
              .font(.footnote)
          }
        }
      }
    }
  }
}

// MARK: Budget info section -

private struct BudgetInfo: View {
  let budget: BudgetModel
  @Binding var editingBudget: BudgetModel??
  
  var body: some View {
    Button(action: onEditBudgetTapped) {
      HStack {
        Text("Edit")
        Spacer()
        Image(systemName: "pencil.line")
      }
    }
    
    if !budget.notes.isEmpty {
      Text(budget.notes).foregroundStyle(.secondary)
    }
    
    ForEach(items, id: \.0) { (title, content) in
      LabeledContent(title, content: { content })
    }
  }
  
  private var items: [(String, AnyView)] {
    [
      ("Period", .init(HStack(spacing: 0) {
        Text(budget.firstDay.toStandardFormatting())
        if budget.firstDay != budget.lastDay {
          Text(" to " + budget.lastDay.toStandardFormatting())
        }
      })),
      ("Total budget", .init(AmountText(amount: budget.amount))),
      ("Total spent", .init(AmountText(amount: budget.totalExpenses))),
      ("Daily amount", .init(AmountText(amount: budget.dailyAmount)))
    ]
  }
  
  private func onEditBudgetTapped() {
    editingBudget = budget
  }
}

// MARK: Recent expenses section -

private struct RecentExpenses: View {
  let budget: BudgetModel
  @Binding var editingExpense: ExpenseModel??
  
  private var listedExpenses: [ExpenseModel] {
    (budget.expenses ?? [])
      .sorted { $0.day > $1.day } // Most recent first
      .prefix(3) // Take 3
      .map { $0 } // Convert back to array
  }
  
  var body: some View {
    Button(action: onAddExpenseTapped, label: {
      HStack {
        Text("Add")
        Spacer()
        Image(systemName: "plus.circle")
      }
    })
    
    if (budget.expenses ?? []).isEmpty {
      Text("No expenses")
        .foregroundStyle(.gray)
      
    } else {
      ForEach(listedExpenses) { expense in
        Button(action: { onEditExpenseTapped(expense) }) {
          VStack {
            ExpenseListItem(item: expense)
          }
          .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
      }
      
      NavigationLink(destination: ViewExpenses(budget: budget)) {
        Text("View all")
      }
    }
  }
  
  private func onAddExpenseTapped() {
    editingExpense = .some(nil)
  }
  
  private func onEditExpenseTapped(_ expense: ExpenseModel) {
    editingExpense = expense
  }
}

// MARK: Preview -

#Preview {
  let config = ModelConfiguration(isStoredInMemoryOnly: true)
  let container = try! ModelContainer(for: BudgetModel.self, configurations: config)
  let budget = BudgetModel(
    name: "My budget",
    notes: "Simple day-to-day budget tracker for my daily expenses",
    amount: 10000,
    firstDay: .today.adding(days: 0),
    lastDay: .today.adding(days: 9),
    expenses: [])
  container.mainContext.insert(budget)
  
  let expenses = [
    ExpenseModel(
      name: "Expense 1",
      notes: "Some notes about this expense that exceed one line or so",
      amount: 1500,
      day: CalendarDate.today),
    ExpenseModel(
      name: "Expense 2",
      notes: "Shorter notes",
      amount: 1000,
      day: CalendarDate.today.adding(days: -10)),
    ExpenseModel(
      name: "Expense 3 (no notes)",
      notes: "",
      amount: 10,
      day: CalendarDate.today.adding(days: -1)),
//    ExpenseModel(
//      name: "Expense 4",
//      amount: 10,
//      day: CalendarDate.today.adding(days: -2)),
//    ExpenseModel(
//      name: "Expense 5",
//      amount: 10,
//      day: CalendarDate.today.adding(days: -10)),
  ]
  expenses.forEach {
    container.mainContext.insert($0)
  }
  budget.expenses = expenses
  
  return NavigationView {
    ViewBudget(budget: budget, showingBudgetsList: .constant(false))
  }
  .modelContainer(container)
  .environmentObject(CurrentDate())
}
