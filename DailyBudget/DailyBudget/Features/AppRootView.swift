import SwiftUI
import SwiftData

let OpenBudgetURLNotification = Notification.Name("OpenBudgetURL")

class SelectionState: ObservableObject {
  @Published var pending: BudgetModel?
}

struct AppRootView: View {
  @EnvironmentObject private var currentDate: CurrentDate
  @Environment(\.modelContext) private var modelContext
  
  @StateObject private var selection = SelectionState()
  
  @State private var currentBudget: BudgetModel?
  @State private var showingBudgetsList = false
  @State private var didSetup = false
  @State private var isEmpty = false
  
  var body: some View {
    NavigationStack {
      if let budget = currentBudget {
        ViewBudget(budget: budget, showingBudgetsList: $showingBudgetsList)
      } else if didSetup, isEmpty {
        emptyState
      }
    }
    .sheet(isPresented: $showingBudgetsList, onDismiss: {
      if let budget = selection.pending {
        currentBudget = budget
      }
    }) {
      BudgetsListSheet()
        .environmentObject(selection)
        .presentationDetents([.medium, .large])
    }
    .onReceive(NotificationCenter.default.publisher(for: OpenBudgetURLNotification)) { notification in
      guard let url = notification.object as? URL else { return }
      handleURL(url)
    }
    .onAppear {
      setup()
    }
  }
  
  private var emptyState: some View {
    VStack(spacing: 16) {
      Text("No budgets yet")
        .font(.title2)
        .foregroundStyle(.secondary)
      Button("Add a budget") {
        showingBudgetsList = true
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }
  
  private func setup() {
    guard !didSetup else { return }
    didSetup = true
    
    PrimaryBudgetManager.migrateExistingUserIfNeeded(context: modelContext)
    PrimaryBudgetManager.autoCreateIfNeeded(context: modelContext)
    
    if let primary = PrimaryBudgetManager.currentPrimary(in: modelContext) {
      currentBudget = primary
    } else if let mostRecent = PrimaryBudgetManager.mostRecentBudget(in: modelContext) {
      currentBudget = mostRecent
    } else {
      isEmpty = true
      showingBudgetsList = true
    }
  }
  
  private func handleURL(_ url: URL) {
    switch AppUrl(url) {
    case .viewBudget(let uuid):
      guard
        let budgets = try? modelContext.fetch(FetchDescriptor<BudgetModel>()),
        let budget = budgets.first(where: { $0.uuid.uuidString == uuid }),
        currentBudget != budget
      else { return }
      currentBudget = budget
    case .viewPrimaryBudget:
      guard
        let budget = PrimaryBudgetManager.currentPrimary(in: modelContext),
        currentBudget != budget
      else { return }
      currentBudget = budget
    default:
      return
    }
  }
}

#Preview {
  AppRootView()
    .modelContainer(for: BudgetModel.self, inMemory: true)
    .environmentObject(CurrentDate())
}
