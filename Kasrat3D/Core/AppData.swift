import Foundation

enum Look: String, Codable, CaseIterable, Identifiable, Sendable {
  case system = "System"
  case light = "Light"
  case dark = "Dark"

  var id: Self { self }
}

/// Everything the app remembers. It is one small JSON file on the phone and never leaves it.
struct AppData: Codable, Equatable, Sendable {
  var routines: [Routine] = Starter.routines
  /// The newest first.
  var logs: [WorkoutLog] = []
  var favourites: Set<String> = []
  /// The last weight of each exercise, in kilograms.
  var weights: [String: Double] = [:]
  var isFemale = false
  var look = Look.system
  var active: WorkoutSession?

  init() {}

  // A file from an older version may miss a key. It must still open.
  init(from decoder: any Decoder) throws {
    let box = try decoder.container(keyedBy: CodingKeys.self)
    self.init()
    routines = try box.decodeIfPresent([Routine].self, forKey: .routines) ?? routines
    logs = try box.decodeIfPresent([WorkoutLog].self, forKey: .logs) ?? logs
    favourites = try box.decodeIfPresent(Set<String>.self, forKey: .favourites) ?? favourites
    weights = try box.decodeIfPresent([String: Double].self, forKey: .weights) ?? weights
    isFemale = try box.decodeIfPresent(Bool.self, forKey: .isFemale) ?? isFemale
    look = (try? box.decodeIfPresent(Look.self, forKey: .look)) ?? look
    // A workout that can't be read is not worth losing the history for.
    active = (try? box.decodeIfPresent(WorkoutSession.self, forKey: .active)) ?? nil
  }
}

struct DataFile: Sendable {
  let url: URL

  func load() -> AppData {
    guard let data = try? Data(contentsOf: url) else { return AppData() }
    do {
      return try JSONDecoder().decode(AppData.self, from: data)
    } catch {
      // Keep the broken file, so that the next save does not destroy it.
      let copy = url.deletingPathExtension().appendingPathExtension("broken.json")
      try? FileManager.default.removeItem(at: copy)
      try? FileManager.default.moveItem(at: url, to: copy)
      return AppData()
    }
  }

  func save(_ data: AppData) throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try JSONEncoder().encode(data).write(to: url, options: .atomic)
  }
}

/// Workouts to begin with. They can be changed and deleted like all others.
enum Starter {
  /// exercise, sets, reps or seconds, rest
  private typealias Line = (id: String, sets: Int, target: Int, timed: Bool, rest: Int)

  static let routines: [Routine] = [
    make("Full Body, No Equipment", [
      ("jumping-jack", 2, 20, false, 30), ("bodyweight-squat", 3, 15, false, 45), ("push-up", 3, 10, false, 60),
      ("bodyweight-alternating-reverse-lunges", 3, 12, false, 45), ("glute-bridge", 3, 15, false, 45),
      ("front-plank-on-elbows", 3, 30, true, 45),
    ]),
    make("Push Day", [
      ("barbell-bench-press", 4, 8, false, 120), ("dumbbell-incline-bench-press", 3, 10, false, 90),
      ("dumbbell-seated-overhead-press", 3, 10, false, 90), ("dumbbell-lateral-raise", 3, 15, false, 60),
      ("cable-rope-pushdown", 3, 12, false, 60),
    ]),
    make("Pull Day", [
      ("lat-pulldown", 4, 10, false, 90), ("barbell-bent-over-row", 3, 8, false, 120),
      ("machine-seated-cable-row", 3, 10, false, 90), ("cable-rope-face-pulls", 3, 15, false, 60),
      ("dumbbell-curl", 3, 12, false, 60),
    ]),
    make("Leg Day", [
      ("barbell-squat", 4, 8, false, 150), ("barbell-romanian-deadlift", 3, 10, false, 120),
      ("machine-leg-press", 3, 12, false, 90), ("seated-leg-curl", 3, 12, false, 60),
      ("standing-calf-raise-machine", 4, 15, false, 45),
    ]),
    make("Daily Mobility", [
      ("cat-camel", 2, 10, false, 15), ("open-book-rotation", 2, 8, false, 15), ("90-90-hip-switches", 2, 10, false, 15),
      ("half-kneeling-hip-flexor-rock", 2, 10, false, 15), ("worlds-greatest-stretch", 2, 30, true, 15),
    ]),
  ]

  private static func make(_ name: String, _ lines: [Line]) -> Routine {
    Routine(name: name, items: lines.map { .init(exerciseID: $0.id, sets: $0.sets, target: $0.target, timed: $0.timed, rest: $0.rest) })
  }
}

private extension RoutineItem {
  init(exerciseID: String, sets: Int, target: Int, timed: Bool, rest: Int) {
    self.id = UUID()
    self.exerciseID = exerciseID
    self.sets = sets
    self.target = target
    self.timed = timed
    self.rest = rest
  }
}
