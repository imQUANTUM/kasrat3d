import SwiftUI

struct ExploreView: View {
  @Environment(AppModel.self) private var app
  @Environment(Store.self) private var store
  @State private var filter = ExerciseFilter()

  var body: some View {
    let found = app.index.search(filter, favourites: store.data.favourites)
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 12) {
          AreaChips(area: $filter.area)
          Text(count(found.count, "exercise"))
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)
          if found.isEmpty { nothing } else { grid(found) }
        }
        .padding(.vertical, 8)
      }
      .background(Color.page)
      .navigationTitle("Explore")
      .searchable(text: $filter.text, prompt: "Bench press, glutes…")
      .autocorrectionDisabled()
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) { FilterMenu(filter: $filter) }
      }
      .navigationDestination(for: ExerciseInfo.self) { ExerciseDetailView(info: $0) }
    }
  }

  private func grid(_ found: [ExerciseInfo]) -> some View {
    LazyVGrid(columns: [GridItem(.adaptive(minimum: 158), spacing: 12)], spacing: 12) {
      ForEach(found) { info in
        NavigationLink(value: info) { ExerciseCard(info: info, isFavourite: store.isFavourite(info.id)) }
          .buttonStyle(.plain)
      }
    }
    .padding(.horizontal, 16)
  }

  private var nothing: some View {
    ContentUnavailableView {
      Label("Nothing found", systemImage: "magnifyingglass")
    } description: {
      Text(filter.onlyFavourites && store.data.favourites.isEmpty
        ? "Tap the heart on an exercise to keep it here." : "Try another word or fewer filters.")
    } actions: {
      Button("Clear search and filters") { filter = ExerciseFilter() }.buttonStyle(QuietButton())
    }
    .padding(.top, 40)
  }
}

struct FilterMenu: View {
  @Binding var filter: ExerciseFilter

  var body: some View {
    Menu {
      Picker("Equipment", selection: $filter.equipment) {
        Text("All").tag(Equipment?.none)
        ForEach(Equipment.allCases) { Text($0.rawValue).tag(Equipment?.some($0)) }
      }
      .pickerStyle(.menu)
      Picker("Type", selection: $filter.kind) {
        Text("All").tag(ExerciseKind?.none)
        ForEach(ExerciseKind.allCases) { Text($0.rawValue).tag(ExerciseKind?.some($0)) }
      }
      .pickerStyle(.menu)
      Button {
        filter.onlyFavourites.toggle()
      } label: {
        Label("Only favourites", systemImage: filter.onlyFavourites ? "checkmark" : "heart")
      }
      if filter.menuCount > 0 {
        Divider()
        Button("Clear filters", role: .destructive) { (filter.equipment, filter.kind, filter.onlyFavourites) = (nil, nil, false) }
      }
    } label: {
      Label("Filter", systemImage: "line.3.horizontal.decrease.circle" + (filter.menuCount > 0 ? ".fill" : ""))
    }
  }
}

private struct ExerciseCard: View {
  let info: ExerciseInfo
  let isFavourite: Bool

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Thumb(id: info.id)
        .frame(maxWidth: .infinity)
        .aspectRatio(1, contentMode: .fit)
      Text(info.name)
        .font(.subheadline.weight(.semibold))
        .multilineTextAlignment(.leading)
        .lineLimit(2, reservesSpace: true)
      Text("\(info.mainMuscle) · \(info.equipment.rawValue)")
        .font(.caption)
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }
    .padding(12)
    .background(Color.card, in: .rect(cornerRadius: 18))
    .overlay(alignment: .topTrailing) {
      if isFavourite {
        Image(systemName: "heart.fill").foregroundStyle(.red).padding(12).accessibilityLabel("Favourite")
      }
    }
    .contentShape(.rect(cornerRadius: 18))
  }
}
