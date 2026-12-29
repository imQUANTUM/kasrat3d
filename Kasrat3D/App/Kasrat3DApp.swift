import SwiftUI

@main
struct Kasrat3DApp: App {
  @State private var app = AppModel()
  @State private var store = Store()

  var body: some Scene {
    WindowGroup {
      RootView()
        .environment(app)
        .environment(store)
    }
  }
}

struct RootView: View {
  @Environment(AppModel.self) private var app
  @Environment(Store.self) private var store

  var body: some View {
    @Bindable var app = app
    Group {
      switch app.state {
      case .loading:
        ProgressView("Loading exercises…")
      case .failed(let reason):
        ContentUnavailableView("Exercises could not be loaded", systemImage: "exclamationmark.triangle", description: Text(reason))
      case .ready:
        TabView {
          Tab("Explore", systemImage: "figure.strengthtraining.traditional") { ExploreView() }
          Tab("Workouts", systemImage: "list.bullet.rectangle") { WorkoutsView() }
          Tab("Progress", systemImage: "chart.bar.fill") { ProgressTab() }
          Tab("Settings", systemImage: "gearshape") { SettingsView() }
        }
        .fullScreenCover(isPresented: $app.showsSession) { SessionView() }
      }
    }
    .tint(Color.primary)
    .preferredColorScheme(store.data.look.scheme)
    .task { await app.load() }
  }
}

extension Look {
  var scheme: ColorScheme? {
    switch self {
    case .system: nil
    case .light: .light
    case .dark: .dark
    }
  }
}
