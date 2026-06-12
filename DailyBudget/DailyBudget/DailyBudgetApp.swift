import SwiftUI
import SwiftData
import WidgetKit
import AppIntents

@main
struct DailyBudgetApp: App {
  private var currentDate = CurrentDate()
  @AppStorage("appearance_preference") private var appearancePreference: Int = 0
  @StateObject var navigation = NavigationState()
  
  private let container = try! ModelContainer(for: BudgetModel.self)
  
  var body: some Scene {
    WindowGroup {
      Home()
      
      // MARK: Provide persistent model container
        .modelContainer(container)
        
      // MARK: Provide and update current date
        .environmentObject(currentDate)
        .onReceive(NotificationCenter.default.publisher(
          for: Notification.Name.NSCalendarDayChanged
        )) { _ in
          currentDate.value = .now
          PrimaryBudgetManager.autoCreateIfNeeded(context: container.mainContext)
        }
      
      // MARK: Provide What's New controller
        .environmentObject(WhatsNewController())
      
      // MARK: Provide navigation
        .environmentObject(navigation)
      
      // MARK: Appearance
        .preferredColorScheme(.init(appearancePreference: appearancePreference))
      
      // MARK: Update widgets when data changes
        .onReceive(NotificationCenter.default.publisher(
          for: Notification.Name.NSManagedObjectContextDidSave
        ), perform: { _ in
          WidgetCenter.shared.reloadAllTimelines()
        })
      
      // MARK: Respond to opening a URL
        .onOpenURL { url in
          navigation.handle(url: url, in: container.mainContext)
        }
      
      // MARK: Migration and auto-creation
        .onAppear {
          PrimaryBudgetManager.migrateExistingUserIfNeeded(context: container.mainContext)
          PrimaryBudgetManager.autoCreateIfNeeded(context: container.mainContext)
        }
    }
  }
}

struct DailyBudgetAppShortcutsProvider: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: AddExpenseIntent(),
      phrases: [
        "Add an expense to my budget with \(.applicationName)",
        "Log an expense with \(.applicationName)",
      ],
      shortTitle: "Add Expense",
      systemImageName: "plus.circle"
    )
  }
}

private extension ColorScheme {
  init?(appearancePreference: Int) {
    switch appearancePreference {
    case 1: self = .light
    case 2: self = .dark
    default: return nil
    }
  }
}
