import Foundation

struct RoutineItem: Codable, Identifiable, Hashable, Sendable {
  var id = UUID()
  var exerciseID: String
  var sets: Int
  /// Reps, or seconds when `timed` is true.
  var target: Int
  var timed: Bool
  /// Seconds of rest after each set.
  var rest: Int

  /// A sensible start that can be changed in the editor.
  init(_ exercise: ExerciseInfo) {
    exerciseID = exercise.id
    timed = exercise.isTimed
    switch exercise.kind {
    case .strength: (sets, target, rest) = (3, exercise.isTimed ? exercise.seconds : 10, exercise.equipment.hasWeight ? 90 : 60)
    case .mobility: (sets, target, rest) = (2, exercise.isTimed ? exercise.seconds : 10, 20)
    // Long rides and runs are one set, sprints and jumps are a few short ones.
    case .cardio: (sets, target, rest) = exercise.seconds >= 300 ? (1, exercise.seconds, 60) : (4, max(20, exercise.seconds), 45)
    }
  }

  static let setRange = 1...10
  static let restRange = 0...300
  static let repRange = 1...50
  static let timeRange = 5...3600

  /// "3 × 10" or "3 × 0:30".
  var summary: String { "\(sets) × \(timed ? Self.clock(target) : String(target))" }

  static func clock(_ seconds: Int) -> String {
    let value = max(0, seconds)
    return "\(value / 60):" + (value % 60 < 10 ? "0" : "") + "\(value % 60)"
  }
}

struct Routine: Codable, Identifiable, Hashable, Sendable {
  var id = UUID()
  var name: String
  var items: [RoutineItem] = []

  var setCount: Int { items.reduce(0) { $0 + $1.sets } }

  /// About four seconds for a rep, plus the rests.
  var minutes: Int {
    let work = items.reduce(0) { $0 + $1.sets * ($1.timed ? $1.target : 4 * $1.target) }
    let rest = items.reduce(0) { $0 + $1.sets * $1.rest } - (items.last?.rest ?? 0)
    return items.isEmpty ? 0 : max(1, Int((Double(work + rest) / 60).rounded()))
  }
}

struct LoggedSet: Codable, Hashable, Sendable {
  var exerciseID: String
  /// Reps, or seconds when `timed` is true.
  var value: Int
  var timed: Bool
  /// In kilograms.
  var weight: Double?
  var date: Date
}

struct WorkoutLog: Codable, Identifiable, Hashable, Sendable {
  var id = UUID()
  var name: String
  var start: Date
  var end: Date
  var sets: [LoggedSet]

  var minutes: Int { max(1, Int((end.timeIntervalSince(start) / 60).rounded())) }
  /// Kilograms times reps, for all sets with a weight.
  var volume: Double { sets.reduce(0) { $0 + ($1.timed ? 0 : ($1.weight ?? 0) * Double($1.value)) } }
  /// Without repeats, in the order of the workout.
  var exerciseIDs: [String] {
    var seen = Set<String>()
    return sets.map(\.exerciseID).filter { seen.insert($0).inserted }
  }
}

/// A workout that is going on. It has no clock of its own: every change gets the time, so it can be saved and resumed.
struct WorkoutSession: Codable, Equatable, Sendable {
  enum Phase: Codable, Equatable, Sendable {
    case work
    case rest(from: Date, until: Date)
    case finished
  }

  private struct Place: Codable, Equatable, Sendable {
    var item, round: Int
  }

  let routine: Routine
  let start: Date
  private(set) var phase: Phase
  private(set) var sets: [LoggedSet] = []
  private var place = Place(item: 0, round: 0)
  /// Where each logged set was done, for `undo`.
  private var history: [Place] = []

  init(_ routine: Routine, at date: Date) {
    // An item without sets could never be finished.
    self.routine = Routine(id: routine.id, name: routine.name, items: routine.items.filter { $0.sets > 0 })
    start = date
    phase = self.routine.items.isEmpty ? .finished : .work
  }

  /// The exercise to do now, or the next one during a rest.
  var item: RoutineItem? { routine.items.indices.contains(place.item) ? routine.items[place.item] : nil }
  var itemNumber: Int { min(place.item + 1, routine.items.count) }
  /// From 1.
  var setNumber: Int { place.round + 1 }
  var canUndo: Bool { !history.isEmpty }

  var progress: Double {
    guard routine.setCount > 0 else { return 1 }
    let before = routine.items.prefix(place.item).reduce(0) { $0 + $1.sets } + place.round
    return min(1, Double(before) / Double(routine.setCount))
  }

  mutating func complete(value: Int, weight: Double?, at date: Date) {
    guard phase != .finished, let item else { return }
    sets.append(LoggedSet(exerciseID: item.exerciseID, value: value, timed: item.timed, weight: weight, date: date))
    history.append(place)
    if place.round + 1 < item.sets { place.round += 1 } else { place = Place(item: place.item + 1, round: 0) }
    if self.item == nil {
      phase = .finished
    } else {
      phase = item.rest > 0 ? .rest(from: date, until: date.addingTimeInterval(Double(item.rest))) : .work
    }
  }

  mutating func endRest() {
    if case .rest = phase { phase = .work }
  }

  mutating func extendRest(by seconds: Double) {
    if case .rest(let from, let until) = phase { phase = .rest(from: from, until: max(from, until.addingTimeInterval(seconds))) }
  }

  /// Leaves the rest of this exercise out.
  mutating func skipExercise() {
    guard phase != .finished else { return }
    place = Place(item: place.item + 1, round: 0)
    phase = item == nil ? .finished : .work
  }

  /// Takes the last set back and returns to it.
  mutating func undo() {
    guard let last = history.popLast() else { return }
    sets.removeLast()
    place = last
    phase = .work
  }

  /// It ends with the last set, even if the phone was put away and the workout is saved a day later.
  var log: WorkoutLog? {
    sets.last.map { WorkoutLog(name: routine.name, start: start, end: max(start, $0.date), sets: sets) }
  }
}
