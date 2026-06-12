import Foundation

/// Safe types representing valid in-app URL destinations
enum AppUrl {
  case viewBudget(uuid: String)
  case viewPrimaryBudget
}

// MARK: To URL -

extension AppUrl {
  var url: URL? {
    switch self {
    case .viewBudget(let uuid):
      var components = URLComponents()
      components.scheme = scheme
      components.path = budgetPath
      components.queryItems = [URLQueryItem(name: budgetIdKey, value: uuid)]
      return components.url
    case .viewPrimaryBudget:
      var components = URLComponents()
      components.scheme = scheme
      components.path = primaryPath
      return components.url
    }
  }
}

// MARK: From URL -

extension AppUrl {
  init?(_ url: URL) {
    guard
      let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
      components.scheme == scheme
    else { return nil }
    
    switch components.path {
    case budgetPath:
      guard
        let queryItem = components.queryItems?.first(where: { $0.name == budgetIdKey }),
        let uuid = queryItem.value
      else { return nil }
      self = .viewBudget(uuid: uuid)
      
    case primaryPath:
      self = .viewPrimaryBudget
      
    default:
      return nil
    }
  }
}

// MARK: Constants -

private let scheme: String = "dailybudget"
private let budgetPath: String = "budget"
private let primaryPath: String = "primary"
private let budgetIdKey: String = "uuid"
