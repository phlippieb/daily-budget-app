import SwiftUI
import SwiftData

struct Settings: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var modelContext
  
  @AppStorage("appearance_preference") private var appearancePreference: Int = 0
  @AppStorage("auto_create_primary") private var isAutoCreationEnabled = true
  
  @State private var primaryBudgetName: String?
  
  var body: some View {
    NavigationView {
      Form {
        Section {
          Picker("Appearance", selection: $appearancePreference) {
            Text("System").tag(0)
            Text("Light").tag(1)
            Text("Dark").tag(2)
          }
        } header: {
          Text("Appearance")
        }
        
        Section {
          Toggle("Auto-create monthly primary", isOn: $isAutoCreationEnabled)
        } header: {
          Text("Primary budget")
        } footer: {
          Text("When enabled, a primary budget for the current month is created automatically with your usual amount.")
        }
        
        Section {
          if let name = primaryBudgetName {
            HStack {
              Text("Current primary")
              Spacer()
              Text(name).foregroundStyle(.secondary)
            }
          } else {
            Text("No primary budget set").foregroundStyle(.secondary)
          }
        }
        
        Section {
          if let version = AppVersion()?.stringValue {
            HStack {
              Text("Version")
              Spacer()
              Text(version).foregroundStyle(.secondary)
            }
          }
        } header: {
          Text("About")
        }
      }
      .navigationTitle("Settings")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Done") { dismiss() }
        }
      }
      .onAppear {
        primaryBudgetName = PrimaryBudgetManager.primaryBudgetDisplayName(in: modelContext)
      }
    }
  }
}

#Preview {
  Settings()
    .modelContainer(for: BudgetModel.self)
}
