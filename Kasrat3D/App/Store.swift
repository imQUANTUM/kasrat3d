import Foundation
import Observation

/// What the user made: workouts, history, favourites and settings. Every change is saved at once.
@MainActor
@Observable
final class Store {
  private(set) var data: AppData
  /// The last save did not work, for example because the phone is full.
  private(set) var saveFailed = false
  @ObservationIgnored private let file: DataFile

  init(file: DataFile = DataFile(url: URL.documentsDirectory.appending(path: "kasrat.json"))) {
    self.file = file
    data = file.load()
  }

  func change(_ edit: (inout AppData) -> Void) {
    edit(&data)
    do {
      try file.save(data)
      saveFailed = false
    } catch {
      saveFailed = true
    }
  }

  // MARK: Favourites

  func isFavourite(_ id: String) -> Bool { data.favourites.contains(id) }

  func toggleFavourite(_ id: String) {
    change { data in
      if data.favourites.remove(id) == nil { data.favourites.insert(id) }
    }
  }

  // MARK: Routines

  func routine(_ id: UUID) -> Routine? { data.routines.first { $0.id == id } }

  /// Adds a new routine, or replaces the one with the same id.
  func save(_ routine: Routine) {
    change { data in
      if let i = data.routines.firstIndex(where: { $0.id == routine.id }) { data.routines[i] = routine } else { data.routines.append(routine) }
    }
  }

  func add(_ exercise: ExerciseInfo, to id: UUID) {
    change { data in
      guard let i = data.routines.firstIndex(where: { $0.id == id }) else { return }
      data.routines[i].items.append(RoutineItem(exercise))
    }
  }

  func duplicate(_ routine: Routine) {
    let items = routine.items.map { item in
      var copy = item
      copy.id = UUID()
      return copy
    }
    save(Routine(name: "\(routine.name) copy", items: items))
  }

  func deleteRoutine(_ id: UUID) {
    change { $0.routines.removeAll { $0.id == id } }
  }

  // MARK: The running workout

  func start(_ routine: Routine) {
    change { $0.active = WorkoutSession(routine, at: .now) }
  }

  func updateSession(_ edit: (inout WorkoutSession) -> Void) {
    guard var session = data.active else { return }
    edit(&session)
    change { $0.active = session }
  }

  func completeSet(value: Int, weight: Double?) {
    guard let id = data.active?.item?.exerciseID else { return }
    updateSession { $0.complete(value: value, weight: weight, at: .now) }
    if let weight { change { $0.weights[id] = weight } }
  }

  /// Moves the running workout into the history. Without a single set there is nothing to keep.
  func finishSession() {
    let log = data.active?.log
    change { data in
      if let log { data.logs.insert(log, at: 0) }
      data.active = nil
    }
  }

  func discardSession() {
    change { $0.active = nil }
  }

  func deleteLog(_ id: UUID) {
    change { $0.logs.removeAll { $0.id == id } }
  }
}
