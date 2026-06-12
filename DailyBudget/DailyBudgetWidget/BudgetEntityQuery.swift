import AppIntents
import SwiftData

struct BudgetEntityQuery: EntityQuery {
  func entities(for identifiers: [BudgetEntity.ID]) async throws -> [BudgetEntity] {
    try await fetchEntities()
      .filter { identifiers.contains($0.uuid) }
      .map { BudgetEntity(budget: $0) }
  }

  /// Returns the initial results shown when a list of options backed by this query is presented.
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
