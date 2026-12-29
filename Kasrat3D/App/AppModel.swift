import ExercisePlayer
import Observation
import UIKit

/// The exercises, which never change while the app runs.
@MainActor
@Observable
final class AppModel {
  enum State: Equatable {
    case loading, ready
    case failed(String)
  }

  private(set) var state = State.loading
  private(set) var index = ExerciseIndex.empty
  /// The same exercises in the form the 3D player wants.
  private(set) var models: [String: Exercise] = [:]
  /// The workout screen is open.
  var showsSession = false

  // Both folders are added to the app as folders, so their structure is kept.
  @ObservationIgnored let library = ExerciseLibrary(folder: AppModel.resources.appending(path: "data"))
  @ObservationIgnored let thumbs = Thumbs(folder: AppModel.resources.appending(path: "assets"))
  private static let resources = Bundle.main.resourceURL ?? Bundle.main.bundleURL

  func load() async {
    guard state != .ready else { return }
    let library = library
    let assets = Self.resources.appending(path: "assets")
    do {
      let (models, index) = try await Task.detached(priority: .userInitiated) {
        let catalog = try Data(contentsOf: library.folder.appending(path: "catalog.json"))
        let meta = try Data(contentsOf: assets.appending(path: "meta.json"))
        return (try library.exercises(), try ExerciseIndex(catalog: catalog, meta: meta))
      }.value
      self.models = Dictionary(models.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
      self.index = index
      state = .ready
    } catch {
      state = .failed("The data folder is missing in this build. Run setup.sh and build the app again.\n\n\(error.localizedDescription)")
    }
  }
}

/// The small pictures of the exercises, cut out of one file per body.
@MainActor
final class Thumbs {
  private let male, female: Data?
  private let cache = NSCache<NSString, UIImage>()

  init(folder: URL) {
    male = try? Data(contentsOf: folder.appending(path: "thumbs-male.bin"), options: .mappedIfSafe)
    female = try? Data(contentsOf: folder.appending(path: "thumbs-female.bin"), options: .mappedIfSafe)
    cache.countLimit = 300
  }

  func image(_ id: String, female isFemale: Bool, in index: ExerciseIndex) -> UIImage? {
    let key = "\(id) \(isFemale)" as NSString
    if let image = cache.object(forKey: key) { return image }
    guard let places = index.pictures[id], let data = isFemale ? female : male else { return nil }
    let range = isFemale ? places.female : places.male
    guard range.upperBound <= data.count, let image = UIImage(data: data.subdata(in: range)) else { return nil }
    cache.setObject(image, forKey: key)
    return image
  }
}
