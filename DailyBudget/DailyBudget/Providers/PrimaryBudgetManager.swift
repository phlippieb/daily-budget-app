import Foundation
import SwiftData

struct PrimaryBudgetManager {
  private static var sharedDefaults: UserDefaults { .shared }
  private static var standardDefaults: UserDefaults { .standard }
  private static var calendar: Calendar { .current }
  
  private static var isAutoCreationEnabled: Bool {
    standardDefaults.object(forKey: "auto_create_primary") as? Bool ?? true
  }
  
  static func currentPrimary(in context: ModelContext) -> BudgetModel? {
    guard let uuid = sharedDefaults.primaryBudgetUUID else { return nil }
    let descriptor = FetchDescriptor<BudgetModel>(
      predicate: #Predicate { $0.uuid == uuid })
    return try? context.fetch(descriptor).first
  }
  
  static func setPrimary(_ budget: BudgetModel) {
    sharedDefaults.primaryBudgetUUID = budget.uuid
  }
  
  static func clearPrimary() {
    sharedDefaults.primaryBudgetUUID = nil
  }
  
  static func autoCreateIfNeeded(context: ModelContext) {
    guard isAutoCreationEnabled else { return }
    
    let today = CalendarDate.today
    let now = today.date
    
    if let current = currentPrimary(in: context),
       current.firstDay <= today, today <= current.lastDay {
      return
    }
    
    let firstOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
    let lastOfMonth = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: firstOfMonth)!
    
    let monthName = now.formatted(.dateTime.month(.wide))
    let year = now.formatted(.dateTime.year(.twoDigits))
    let name = "\(monthName) \(year)"
    
    let mostRecentPrimary = mostRecentPrimaryBudget(in: context)
    let fallbackBudget = mostRecentBudget(in: context)
    let source = mostRecentPrimary ?? fallbackBudget
    let amount = source?.amount ?? 0
    
    let budget = BudgetModel(
      name: name,
      notes: "",
      amount: amount,
      firstDay: CalendarDate(date: firstOfMonth),
      lastDay: CalendarDate(date: lastOfMonth),
      expenses: [])
    context.insert(budget)
    setPrimary(budget)
  }
  
  static func migrateExistingUserIfNeeded(context: ModelContext) {
    guard sharedDefaults.primaryBudgetUUID == nil else { return }
    
    let today = CalendarDate.today
    let descriptor = FetchDescriptor<BudgetModel>(
      sortBy: [.init(\BudgetModel.startDate, order: .reverse)])
    guard let budgets = try? context.fetch(descriptor) else { return }
    
    let active = budgets.filter { $0.firstDay <= today && today <= $0.lastDay }
    
    if active.count == 1, let single = active.first {
      setPrimary(single)
    }
  }
  
  private static func mostRecentPrimaryBudget(in context: ModelContext) -> BudgetModel? {
    guard let uuid = sharedDefaults.primaryBudgetUUID else { return nil }
    let descriptor = FetchDescriptor<BudgetModel>(
      predicate: #Predicate { $0.uuid == uuid },
      sortBy: [.init(\BudgetModel.startDate, order: .reverse)])
    return try? context.fetch(descriptor).first
  }
  
  static func mostRecentBudget(in context: ModelContext) -> BudgetModel? {
    let descriptor = FetchDescriptor<BudgetModel>(
      sortBy: [.init(\BudgetModel.startDate, order: .reverse)])
    return try? context.fetch(descriptor).first
  }
  
  static func mostRecentPrimaryBudgetIncludingPast(in context: ModelContext) -> BudgetModel? {
    guard let uuid = sharedDefaults.primaryBudgetUUID else {
      return mostRecentBudget(in: context)
    }
    let descriptor = FetchDescriptor<BudgetModel>(
      predicate: #Predicate { $0.uuid == uuid },
      sortBy: [.init(\BudgetModel.startDate, order: .reverse)])
    return try? context.fetch(descriptor).first
  }
  
  static func primaryBudgetDisplayName(in context: ModelContext) -> String? {
    currentPrimary(in: context)?.name
  }
}
