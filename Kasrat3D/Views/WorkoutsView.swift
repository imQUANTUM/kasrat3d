import SwiftUI

struct WorkoutsView: View {
  @Environment(AppModel.self) private var app
  @Environment(Store.self) private var store
  @State private var editing: Routine?

  var body: some View {
    NavigationStack {
      List {
        if let session = store.data.active {
          Section("Not finished") {
            Button {
              app.showsSession = true
            } label: {
              VStack(alignment: .leading, spacing: 6) {
                Text(session.routine.name).font(.headline)
                ProgressView(value: session.progress)
                Text("Tap to continue").font(.subheadline).foregroundStyle(.secondary)
              }
            }
            .buttonStyle(.plain)
          }
        }
        Section {
          ForEach(store.data.routines) { routine in
            NavigationLink(value: routine.id) { RoutineRow(routine: routine) }
              .contextMenu {
                Button("Edit", systemImage: "pencil") { editing = routine }
                Button("Duplicate", systemImage: "plus.square.on.square") { store.duplicate(routine) }
                Button("Delete", systemImage: "trash", role: .destructive) { store.deleteRoutine(routine.id) }
              }
          }
          .onDelete { places in
            for id in places.map({ store.data.routines[$0].id }) { store.deleteRoutine(id) }
          }
          .onMove { from, to in store.change { $0.routines.move(fromOffsets: from, toOffset: to) } }
        }
      }
      .overlay {
        if store.data.routines.isEmpty && store.data.active == nil {
          ContentUnavailableView {
            Label("No workouts yet", systemImage: "list.bullet.rectangle")
          } description: {
            Text("Put a few exercises together and train them with a rest timer.")
          } actions: {
            Button("New workout") { editing = Routine(name: "") }.buttonStyle(QuietButton())
          }
        }
      }
      .navigationTitle("Workouts")
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button("New workout", systemImage: "plus") { editing = Routine(name: "") }
        }
      }
      .navigationDestination(for: UUID.self) { RoutineView(id: $0) }
      .navigationDestination(for: ExerciseInfo.self) { ExerciseDetailView(info: $0) }
      .sheet(item: $editing) { RoutineEditor(routine: $0) }
    }
  }
}

private struct RoutineRow: View {
  let routine: Routine

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(routine.name).font(.headline)
      Text("\(count(routine.items.count, "exercise")) · \(routine.minutes) min").font(.subheadline).foregroundStyle(.secondary)
      if !routine.items.isEmpty {
        HStack(spacing: 4) {
          ForEach(routine.items.prefix(5)) { Thumb(id: $0.exerciseID).frame(width: 48, height: 48) }
        }
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.vertical, 4)
  }
}

struct RoutineView: View {
  let id: UUID
  @Environment(AppModel.self) private var app
  @Environment(Store.self) private var store
  @Environment(\.dismiss) private var dismiss
  @State private var editing: Routine?
  @State private var asksToReplace = false

  var body: some View {
    if let routine = store.routine(id) {
      List {
        Section {
          ForEach(routine.items) { item in
            if let info = app.index.byID[item.exerciseID] {
              NavigationLink(value: info) { ExerciseRow(info: info, detail: detail(item)) }
            }
          }
        } footer: {
          Text("\(count(routine.setCount, "set")) · about \(routine.minutes) min")
        }
      }
      .safeAreaInset(edge: .bottom) {
        Button("Start workout") {
          if store.data.active == nil { start(routine) } else { asksToReplace = true }
        }
        .buttonStyle(MainButton())
        .disabled(routine.items.isEmpty)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.page)
      }
      .navigationTitle(routine.name)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) { Button("Edit") { editing = routine } }
      }
      .sheet(item: $editing) { RoutineEditor(routine: $0) }
      .confirmationDialog("Another workout is not finished", isPresented: $asksToReplace, titleVisibility: .visible) {
        Button("Continue \(store.data.active?.routine.name ?? "it")") { app.showsSession = true }
        Button("Save it and start this one") {
          store.finishSession()
          start(routine)
        }
      }
    } else {
      // It was deleted in the editor.
      Color.clear.onAppear { dismiss() }
    }
  }

  private func start(_ routine: Routine) {
    store.start(routine)
    app.showsSession = true
  }

  private func detail(_ item: RoutineItem) -> String {
    item.rest == 0 ? item.summary : "\(item.summary) · rest \(RoutineItem.clock(item.rest))"
  }
}
