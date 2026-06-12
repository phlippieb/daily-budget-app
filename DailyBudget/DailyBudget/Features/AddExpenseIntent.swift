import AppIntents
import SwiftData
import WidgetKit

struct BudgetEntity: AppEntity, Identifiable {
  typealias ID = UUID
  var id: ID
  var name: String

  var displayRepresentation: DisplayRepresentation {
    DisplayRepresentation(title: LocalizedStringResource(stringLiteral: name))
  }

  static var defaultQuery = BudgetEntityQuery()

  static var typeDisplayRepresentation: TypeDisplayRepresentation = "Budget"

  init(id: ID, name: String) {
    self.id = id
    self.name = name
  }

  init(budget: BudgetModel) {
    self.id = budget.uuid
    self.name = budget.name
  }
}

struct BudgetEntityQuery: EntityQuery {
  func entities(for identifiers: [BudgetEntity.ID]) async throws -> [BudgetEntity] {
    try await fetchEntities()
      .filter { identifiers.contains($0.uuid) }
      .map { BudgetEntity(budget: $0) }
  }

  func suggestedEntities() async throws -> [BudgetEntity] {
    let all = try await fetchEntities()
    let today = CalendarDate.today
    
    let active = all.filter {
      BudgetProgressInfo(budget: $0, date: today).isActive
    }
    
    var result = [BudgetEntity]()
    let shared = UserDefaults(suiteName: "dev.phlippieb.dailbudgetapp")
    if
      let uuidString = shared?.string(forKey: "primary_budget_uuid"),
      let uuid = UUID(uuidString: uuidString),
      let primary = all.first(where: { $0.uuid == uuid }) {
      result.append(BudgetEntity(budget: primary))
    }
    result.append(contentsOf: active.map(BudgetEntity.init))
    
    return result
  }
}

private extension BudgetEntityQuery {
  func fetchEntities() async throws -> [BudgetModel] {
    let configuration = ModelConfiguration()
    let fetchDescriptor = FetchDescriptor<BudgetModel>(
      sortBy: [.init(\BudgetModel.endDate, order: .reverse)]
    )
    
    let container = try ModelContainer(
        for: BudgetModel.self, configurations: configuration)
    
    let context = ModelContext(container)
    return try context.fetch(fetchDescriptor)
  }
}

struct AddExpenseIntent: AppIntent {
  static var title: LocalizedStringResource = "Add Expense"
  static var description = IntentDescription("Adds an expense to your primary budget.")
  
  @Parameter(title: "Amount", requestValueDialog: "How much?")
  var amount: Double
  
  @Parameter(title: "Name", requestValueDialog: "What for?")
  var name: String
  
  @Parameter(title: "Budget")
  var budget: BudgetEntity?
  
  static var parameterSummary: some ParameterSummary {
    Summary("Add \(\.$amount) for \(\.$name) to \(\.$budget)")
  }
  
  func perform() async throws -> some IntentResult & ProvidesDialog {
    let container = try ModelContainer(for: BudgetModel.self)
    let context = ModelContext(container)
    
    guard let resolvedBudget = try resolveBudget(in: context) else {
      throw $budget.needsValueError(.init(
        "Please select a budget or set a primary budget in Settings."))
    }
    
    let expense = ExpenseModel(
      name: name,
      notes: "",
      amount: amount,
      date: .now)
    context.insert(expense)
    resolvedBudget.expenses?.append(expense)
    try context.save()
    
    WidgetCenter.shared.reloadAllTimelines()
    
    return .result(dialog: "Added \(name) for \(amount.formatted(.number.precision(.fractionLength(2))))")
  }
  
  private func resolveBudget(in context: ModelContext) throws -> BudgetModel? {
    if let entity = budget {
      let id = entity.id
      let descriptor = FetchDescriptor<BudgetModel>(
        predicate: #Predicate { $0.uuid == id })
      return try context.fetch(descriptor).first
    }
    return PrimaryBudgetManager.currentPrimary(in: context)
  }
}
