import SwiftUI

struct RoutineEditor: View {
  @State var routine: Routine
  @Environment(AppModel.self) private var app
  @Environment(Store.self) private var store
  @Environment(\.dismiss) private var dismiss
  @State private var picking = false
  @State private var asksToDelete = false

  private var isNew: Bool { store.routine(routine.id) == nil }

  var body: some View {
    NavigationStack {
      Form {
        Section { TextField("Name, for example Push Day", text: $routine.name) }
        Section {
          ForEach($routine.items) { $item in ItemEditor(item: $item, info: app.index.byID[item.exerciseID]) }
            .onDelete { routine.items.remove(atOffsets: $0) }
            .onMove { routine.items.move(fromOffsets: $0, toOffset: $1) }
          Button("Add exercises", systemImage: "plus") { picking = true }
        } header: {
          HStack {
            Text("Exercises")
            Spacer()
            if !routine.items.isEmpty { EditButton().font(.footnote.weight(.semibold)).textCase(nil) }
          }
        } footer: {
          if !routine.items.isEmpty { Text("\(count(routine.setCount, "set")) · about \(routine.minutes) min") }
        }
        if !isNew {
          Section { Button("Delete workout", role: .destructive) { asksToDelete = true } }
        }
      }
      .navigationTitle(isNew ? "New workout" : "Edit workout")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).disabled(routine.items.isEmpty) }
      }
      .sheet(isPresented: $picking) {
        ExercisePicker { routine.items += $0.map(RoutineItem.init) }
      }
      .confirmationDialog("Delete this workout?", isPresented: $asksToDelete, titleVisibility: .visible) {
        Button("Delete", role: .destructive) {
          store.deleteRoutine(routine.id)
          dismiss()
        }
      } message: {
        Text("Your history stays.")
      }
    }
    // A swipe must not throw the changes away.
    .interactiveDismissDisabled()
  }

  private func save() {
    var result = routine
    result.name = routine.name.trimmingCharacters(in: .whitespacesAndNewlines)
    if result.name.isEmpty { result.name = "My workout" }
    store.save(result)
    dismiss()
  }
}

private struct ItemEditor: View {
  @Binding var item: RoutineItem
  let info: ExerciseInfo?

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack(spacing: 12) {
        Thumb(id: item.exerciseID).frame(width: 44, height: 44)
        Text(info?.name ?? item.exerciseID).font(.body.weight(.medium))
      }
      HStack {
        menu("Sets", $item.sets, Array(RoutineItem.setRange)) { count($0, "set") }
        Spacer(minLength: 0)
        if item.timed {
          menu("Time", $item.target, [10, 15, 20, 30, 40, 45, 60, 90, 120, 180, 300, 600, 900, 1200, 1800, 2700, 3600]) { RoutineItem.clock($0) }
        } else {
          menu("Reps", $item.target, Array(RoutineItem.repRange)) { count($0, "rep") }
        }
        Spacer(minLength: 0)
        menu("Rest", $item.rest, [0, 10, 15, 20, 30, 45, 60, 75, 90, 120, 150, 180, 240, 300]) {
          $0 == 0 ? "No rest" : "Rest \(RoutineItem.clock($0))"
        }
      }
    }
  }

  private func menu(_ title: String, _ value: Binding<Int>, _ options: [Int], label: @escaping (Int) -> String) -> some View {
    Picker(title, selection: value) {
      // A value that is not in the list must still be shown.
      ForEach(Set(options + [value.wrappedValue]).sorted(), id: \.self) { Text(label($0)).tag($0) }
    }
    .pickerStyle(.menu)
    .labelsHidden()
    .fixedSize()
  }
}

/// Choose one or more exercises for a workout.
struct ExercisePicker: View {
  let onAdd: ([ExerciseInfo]) -> Void
  @Environment(AppModel.self) private var app
  @Environment(Store.self) private var store
  @Environment(\.dismiss) private var dismiss
  @State private var filter = ExerciseFilter()
  @State private var picked: [ExerciseInfo] = []

  var body: some View {
    NavigationStack {
      List {
        Section {
          ForEach(app.index.search(filter, favourites: store.data.favourites)) { info in
            let isPicked = picked.contains(info)
            Button {
              if isPicked { picked.removeAll { $0 == info } } else { picked.append(info) }
            } label: {
              HStack {
                ExerciseRow(info: info)
                Image(systemName: isPicked ? "checkmark.circle.fill" : "circle")
                  .font(.title3)
                  .foregroundStyle(isPicked ? Color.primary : Color.secondary)
              }
              .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isPicked ? [.isSelected] : [])
          }
        } header: {
          AreaChips(area: $filter.area).textCase(nil).listRowInsets(EdgeInsets())
        }
      }
      .listStyle(.plain)
      .searchable(text: $filter.text, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search exercises")
      .autocorrectionDisabled()
      // Not in the toolbar, because that is hidden during a search.
      .safeAreaInset(edge: .bottom) {
        if !picked.isEmpty {
          Button("Add \(count(picked.count, "exercise"))") {
            onAdd(picked)
            dismiss()
          }
          .buttonStyle(MainButton())
          .padding(.horizontal, 16)
          .padding(.vertical, 10)
          .background(Color.page)
        }
      }
      .navigationTitle("Add exercises")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        ToolbarItem(placement: .topBarTrailing) { FilterMenu(filter: $filter) }
      }
    }
  }
}
