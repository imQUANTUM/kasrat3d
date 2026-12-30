import ExercisePlayer
import SwiftUI
import UIKit

/// What the 3D player shows. A screen changes it, and the player reports back to it.
@MainActor
@Observable
final class StageModel {
  enum Status { case loading, ready, failed }

  var status = Status.loading
  var playing = true
  var speed = 1.0
  /// 1 is the first muscle of the exercise, 0 is all of them.
  var muscle = 0
  private(set) var mistake: Exercise.Mistake?
  /// False shows the good form at the place of the mistake.
  var wrong = true
  @ObservationIgnored fileprivate weak var view: ExercisePlayerView?

  func show(_ mistake: Exercise.Mistake?) {
    self.mistake = mistake
    wrong = true
    muscle = 0
  }

  func isolate(_ muscle: Int) {
    mistake = nil
    self.muscle = self.muscle == muscle ? 0 : muscle
  }

  /// Back to the start, for another exercise on the same screen.
  func reset() {
    show(nil)
    playing = true
  }

  var frame: Int {
    get { view?.currentFrame ?? 0 }
    set { view?.currentFrame = newValue }
  }
}

/// The player of the package, plus slow motion and a loading state.
struct PlayerStage: View {
  let exercise: Exercise
  let model: StageModel
  @Environment(AppModel.self) private var app
  @Environment(Store.self) private var store
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    player
      .accessibilityElement()
      .accessibilityLabel("3D model of \(exercise.name)")
      .accessibilityHint("Drag to turn, pinch to zoom, tap a muscle to show only that one")
  }

  @ViewBuilder private var player: some View {
    #if targetEnvironment(simulator) && arch(x86_64)
      // Apple's 3D engine stops the app when it starts in the simulator of an Intel Mac.
      ContentUnavailableView("No 3D in this simulator", systemImage: "cube.transparent",
                             description: Text("It needs an iPhone or a Mac with an Apple chip."))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    #else
      PlayerHost(exercise: exercise, sex: store.data.isFemale ? .female : .male, library: app.library,
                 theme: scheme == .dark ? .dark : .softBlue, playing: model.playing, speed: model.speed,
                 muscle: model.muscle, mistake: model.mistake, wrong: model.wrong, model: model)
        .overlay {
          switch model.status {
          case .loading: ProgressView().controlSize(.large)
          case .failed: ContentUnavailableView("This exercise could not be shown", systemImage: "cube.transparent")
          case .ready: EmptyView()
          }
        }
    #endif
  }
}

private struct PlayerHost: UIViewRepresentable {
  let exercise: Exercise
  let sex: ExerciseSex
  let library: ExerciseLibrary
  let theme: ExerciseTheme
  let playing: Bool
  let speed: Double
  let muscle: Int
  let mistake: Exercise.Mistake?
  let wrong: Bool
  let model: StageModel

  func makeCoordinator() -> Coordinator { Coordinator(model) }

  func makeUIView(context: Context) -> ExercisePlayerView {
    let view = ExercisePlayerView()
    let coordinator = context.coordinator
    coordinator.view = view
    model.view = view
    view.onReady = { [weak coordinator] in coordinator?.ready() }
    view.onError = { [weak coordinator] _ in coordinator?.model.status = .failed }
    view.onMuscle = { [weak coordinator] muscle in coordinator?.tapped(muscle) }
    return view
  }

  func updateUIView(_ view: ExercisePlayerView, context: Context) {
    let coordinator = context.coordinator
    // "tempo" is a mistake of speed, so it always runs at its own speed.
    let slow = playing && speed < 1 && !(mistake?.id == "tempo" && wrong)
    view.theme = theme
    view.playing = playing && !slow
    view.wrong = wrong
    view.mistake = mistake
    coordinator.slowMotion(slow ? speed * Double(exercise.fps) : nil)
    coordinator.select(muscle)
    coordinator.load("\(exercise.id) \(sex.rawValue)") { view.load(exercise, sex, from: library, accent: .systemRed) }
  }

  static func dismantleUIView(_ view: ExercisePlayerView, coordinator: Coordinator) {
    coordinator.slowMotion(nil)
    view.playing = false
  }

  @MainActor
  final class Coordinator: NSObject {
    let model: StageModel
    weak var view: ExercisePlayerView?
    private var shown: String?
    private var muscle = 0
    private var clock: CADisplayLink?
    private var last: CFTimeInterval?
    private var framesPerSecond = 0.0
    private var rest = 0.0

    init(_ model: StageModel) { self.model = model }

    func load(_ name: String, _ action: () -> Void) {
      guard shown != name else { return }
      shown = name
      action()
      // SwiftUI does not allow a change while it updates its views.
      Task { [model] in model.status = .loading }
    }

    func ready() {
      model.status = .ready
      // A new body starts with all muscles.
      muscle = 0
      select(model.muscle)
    }

    func tapped(_ muscle: Int) {
      self.muscle = muscle
      model.muscle = muscle
    }

    func select(_ muscle: Int) {
      guard self.muscle != muscle else { return }
      self.muscle = muscle
      view?.select(muscle: muscle)
    }

    /// The package only plays at full speed. For slow motion it is paused and moved frame by frame.
    func slowMotion(_ framesPerSecond: Double?) {
      guard let framesPerSecond else {
        clock?.invalidate()
        (clock, last, rest) = (nil, nil, 0)
        return
      }
      self.framesPerSecond = framesPerSecond
      guard clock == nil else { return }
      let clock = CADisplayLink(target: self, selector: #selector(tick))
      clock.add(to: .main, forMode: .common)
      self.clock = clock
    }

    @objc private func tick(_ link: CADisplayLink) {
      // After a pause of the app it goes on where it was.
      let passed = min(0.1, max(0, link.timestamp - (last ?? link.timestamp)))
      last = link.timestamp
      rest += passed * framesPerSecond
      let steps = Int(rest)
      guard steps > 0, let view, view.window != nil, view.frameCount > 0 else { return }
      rest -= Double(steps)
      view.currentFrame = (view.currentFrame + steps) % view.frameCount
    }
  }
}
