import Foundation

/// What you need to do the exercise. The raw values are also the names on screen and in `meta.json`.
enum Equipment: String, Codable, CaseIterable, Identifiable, Sendable {
  case bodyweight = "Bodyweight"
  case dumbbell = "Dumbbell"
  case barbell = "Barbell"
  case kettlebell = "Kettlebell"
  case machine = "Machine"
  case cable = "Cable"
  case band = "Band"
  case suspension = "Suspension"
  case other = "Other"

  var id: Self { self }

  /// Whether it makes sense to write down kilograms.
  var hasWeight: Bool {
    switch self {
    case .dumbbell, .barbell, .kettlebell, .machine, .cable: true
    case .bodyweight, .band, .suspension, .other: false
    }
  }
}

enum ExerciseKind: String, Codable, CaseIterable, Identifiable, Sendable {
  case strength = "Strength"
  case cardio = "Cardio"
  case mobility = "Mobility"

  var id: Self { self }
}

enum BodyArea: String, CaseIterable, Identifiable, Sendable {
  case chest = "Chest"
  case back = "Back"
  case shoulders = "Shoulders"
  case arms = "Arms"
  case core = "Core"
  case legs = "Legs"
  case neck = "Neck"

  var id: Self { self }

  init?(muscle: String) {
    switch muscle {
    case "Chest": self = .chest
    case "Lats", "Upper Back", "Lower Back", "Traps": self = .back
    case "Front Delts", "Side Delts", "Rear Delts": self = .shoulders
    case "Biceps", "Triceps", "Forearms": self = .arms
    case "Core", "Obliques", "Hip Flexors": self = .core
    case "Quads", "Hamstrings", "Glutes", "Calves", "Adductors", "Abductors", "Tibialis": self = .legs
    case "Neck": self = .neck
    default: return nil
    }
  }
}

/// One exercise with everything the lists and workouts need. The 3D player reads its own copy of the catalogue.
struct ExerciseInfo: Identifiable, Hashable, Sendable {
  struct Muscle: Hashable, Sendable {
    let name: String
    let share: Double
  }

  let id: String
  let name: String
  let muscles: [Muscle]
  let equipment: Equipment
  let kind: ExerciseKind
  /// Seconds for one set, or 0 when the exercise is counted in reps.
  let seconds: Int

  /// The name without capitals, accents and hyphens, once with and once without spaces.
  fileprivate let words: String
  fileprivate let joined: String

  var isTimed: Bool { seconds > 0 }
  var mainMuscle: String { muscles.first?.name ?? kind.rawValue }

  /// How hard this area works, from 0 to 1.
  func share(of area: BodyArea) -> Double {
    muscles.filter { BodyArea(muscle: $0.name) == area }.map(\.share).max() ?? 0
  }

  /// The areas that really work, not the ones that only help a little.
  var areas: Set<BodyArea> {
    Set(muscles.filter { $0.share >= 0.5 }.compactMap { BodyArea(muscle: $0.name) })
  }

  static func == (a: Self, b: Self) -> Bool { a.id == b.id }
  func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct ExerciseFilter: Equatable, Sendable {
  var text = ""
  var area: BodyArea?
  var equipment: Equipment?
  var kind: ExerciseKind?
  var onlyFavourites = false

  /// The choices in the filter menu, without the search text and the row of areas.
  var menuCount: Int { (equipment == nil ? 0 : 1) + (kind == nil ? 0 : 1) + (onlyFavourites ? 1 : 0) }
}

struct ExerciseIndex: Sendable {
  /// Where a small picture is in `thumbs-male.bin` or `thumbs-female.bin`: start and length.
  struct Pictures: Sendable {
    let male, female: Range<Int>
  }

  let all: [ExerciseInfo]
  let byID: [String: ExerciseInfo]
  let pictures: [String: Pictures]

  static let empty = ExerciseIndex()
  private init() { (all, byID, pictures) = ([], [:], [:]) }

  init(catalog: Data, meta: Data) throws {
    struct Entry: Decodable {
      struct Muscle: Decodable {
        let name: String
        let share: Double
      }
      let id, name: String
      let muscles: [Muscle]
    }
    struct Meta: Decodable {
      let equipment: Equipment
      let kind: ExerciseKind
      let seconds: Int
      let male, female: [Int]
    }
    let decoder = JSONDecoder()
    let details = try decoder.decode([String: Meta].self, from: meta)
    var pictures = [String: Pictures]()
    all = try decoder.decode([Entry].self, from: catalog).map { entry in
      let detail = details[entry.id]
      if let detail, detail.male.count == 2, detail.female.count == 2 {
        pictures[entry.id] = Pictures(male: detail.male[0]..<detail.male[0] + detail.male[1],
                                      female: detail.female[0]..<detail.female[0] + detail.female[1])
      }
      // A few exercises name a muscle twice. The first one is the harder working one.
      var seen = Set<String>()
      let words = Self.plain(entry.name)
      return ExerciseInfo(id: entry.id, name: entry.name,
                          muscles: entry.muscles.filter { seen.insert($0.name).inserted }.map { .init(name: $0.name, share: $0.share) },
                          equipment: detail?.equipment ?? .other, kind: detail?.kind ?? .strength, seconds: detail?.seconds ?? 0,
                          words: words, joined: words.replacingOccurrences(of: " ", with: ""))
    }
    byID = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    self.pictures = pictures
  }

  /// "Push-Up" and "push up" become the same.
  static func plain(_ text: String) -> String {
    text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US"))
      .split { !$0.isLetter && !$0.isNumber }
      .joined(separator: " ")
  }

  func search(_ filter: ExerciseFilter, favourites: Set<String>) -> [ExerciseInfo] {
    let query = Self.plain(filter.text)
    let words = query.split(separator: " ").map(String.init)
    let joined = words.joined()
    let found = all.filter { exercise in
      if let area = filter.area, exercise.share(of: area) < 0.5 { return false }
      if let equipment = filter.equipment, exercise.equipment != equipment { return false }
      if let kind = filter.kind, exercise.kind != kind { return false }
      if filter.onlyFavourites, !favourites.contains(exercise.id) { return false }
      return words.isEmpty || words.allSatisfy(exercise.words.contains) || exercise.joined.contains(joined)
        || exercise.muscles.contains { $0.share >= 0.5 && Self.plain($0.name).hasPrefix(query) }
    }
    // `sorted` is stable, so exercises that are equal keep the order of the catalogue.
    if !words.isEmpty {
      func rank(_ exercise: ExerciseInfo) -> Int {
        if exercise.words == query || exercise.joined == joined { return 0 }
        if exercise.words.hasPrefix(query) || exercise.joined.hasPrefix(joined) { return 1 }
        return words.allSatisfy(exercise.words.contains) || exercise.joined.contains(joined) ? 2 : 3
      }
      return found.map { ($0, rank($0)) }.sorted { $0.1 < $1.1 }.map(\.0)
    }
    if let area = filter.area {
      return found.map { ($0, $0.share(of: area)) }.sorted { $0.1 > $1.1 }.map(\.0)
    }
    return found
  }
}
