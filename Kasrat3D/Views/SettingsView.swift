import SwiftUI

struct SettingsView: View {
  @Environment(AppModel.self) private var app
  @Environment(Store.self) private var store

  var body: some View {
    NavigationStack {
      Form {
        Section("3D body") {
          Picker("3D body", selection: binding(\.isFemale)) {
            Text("Male").tag(false)
            Text("Female").tag(true)
          }
          .pickerStyle(.segmented)
          .labelsHidden()
        }
        Section("Appearance") {
          Picker("Appearance", selection: binding(\.look)) {
            ForEach(Look.allCases) { Text($0.rawValue).tag($0) }
          }
          .pickerStyle(.segmented)
          .labelsHidden()
        }
        if store.saveFailed {
          Section {
            Label("The last change could not be saved. Check the free space on your iPhone.", systemImage: "exclamationmark.triangle")
              .foregroundStyle(.red)
          }
        }
        Section {
          LabeledContent("Exercises", value: "\(app.index.all.count)")
          LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
          NavigationLink("Licenses") { LicensesView() }
        } footer: {
          Text("Everything stays on this iPhone: there is no account, and the app does not use the internet. The muscle colours show roughly which muscles work, they are not measurements. This is not medical advice.")
        }
      }
      .navigationTitle("Settings")
    }
  }

  private func binding<Value>(_ path: WritableKeyPath<AppData, Value>) -> Binding<Value> {
    Binding(get: { store.data[keyPath: path] }, set: { new in store.change { $0[keyPath: path] = new } })
  }
}

/// Both parts are under the MIT License, which asks to show these texts in the app.
private struct LicensesView: View {
  var body: some View {
    List {
      Section("3D exercises, body models and player") {
        Text("From github.com/cihataykas/talktofit-3d-exercises. This app is not made or endorsed by its author.")
        Text(Self.mit("Copyright (c) 2026 Mustafa Cihat Aykaş")).font(.footnote)
      }
      Section("Gym machines and benches") {
        Text("From github.com/devteamdrew/gym3d.")
        Text(Self.mit("Copyright (c) 2026 devteamdrew")).font(.footnote)
      }
    }
    .navigationTitle("Licenses")
    .navigationBarTitleDisplayMode(.inline)
  }

  private static func mit(_ owner: String) -> String {
    """
    MIT License

    \(owner)

    Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
    """
  }
}
