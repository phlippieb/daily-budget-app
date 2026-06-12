import Foundation

extension UserDefaults {
  static let shared = UserDefaults(suiteName: "dev.phlippieb.dailbudgetapp")!
}

extension UserDefaults {
  var primaryBudgetUUID: UUID? {
    get {
      guard let string = string(forKey: "primary_budget_uuid") else { return nil }
      return UUID(uuidString: string)
    }
    set { set(newValue?.uuidString, forKey: "primary_budget_uuid") }
  }
}
