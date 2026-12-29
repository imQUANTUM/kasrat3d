import Foundation

/// Numbers for the Progress tab, made from the finished workouts.
struct ProgressReport {
  struct Area: Identifiable {
    let area: BodyArea
    let sets: Int
    var id: BodyArea { area }
  }

  /// Weeks in a row with at least one workout. A week that has just started does not break it.
  let weekStreak: Int
  let workoutsThisWeek: Int
  let minutesThisWeek: Int
  /// Sets for each area in the last seven days, most first.
  let areas: [Area]

  init(_ logs: [WorkoutLog], index: ExerciseIndex, now: Date, calendar: Calendar) {
    func week(_ date: Date) -> Date { calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date) }
    let thisWeek = week(now)
    let current = logs.filter { week($0.start) == thisWeek }
    workoutsThisWeek = current.count
    minutesThisWeek = current.reduce(0) { $0 + $1.minutes }

    let active = Set(logs.map { week($0.start) })
    func before(_ start: Date) -> Date { week(calendar.date(byAdding: .day, value: -3, to: start) ?? start) }
    var cursor = active.contains(thisWeek) ? thisWeek : before(thisWeek)
    var streak = 0
    while active.contains(cursor) {
      streak += 1
      cursor = before(cursor)
    }
    weekStreak = streak

    let since = calendar.date(byAdding: .day, value: -7, to: now) ?? now
    var counts = [BodyArea: Int]()
    for set in logs.flatMap(\.sets) where set.date > since && set.date <= now {
      for area in index.byID[set.exerciseID]?.areas ?? [] { counts[area, default: 0] += 1 }
    }
    areas = BodyArea.allCases.compactMap { area in counts[area].map { Area(area: area, sets: $0) } }.sorted { $0.sets > $1.sets }
  }
}
