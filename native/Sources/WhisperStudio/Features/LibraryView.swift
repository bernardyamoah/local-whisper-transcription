import SwiftUI

struct LibraryView: View {
    @Environment(StudioStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var searchFocused: Bool
    @State private var selection = LibrarySelection()
    @State private var targeted = false
    private var emptyLibrary: Bool { store.jobs.isEmpty && store.libraryQuery.isEmpty }
    private let sorts = [("newest", "Newest"), ("oldest", "Oldest"), ("title", "Title"), ("duration", "Duration")]

    var body: some View {
        @Bindable var store = store
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Spacer()
                if !emptyLibrary {
                    if selection.selecting || !store.jobs.isEmpty {
                        Button(selection.selecting ? "Done" : "Select") {
                            selection.selecting.toggle(); selection.selected.removeAll()
                        }.studioButton(selection.selecting ? .primary : .secondary).disabled(selection.deleting)
                    }
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").foregroundStyle(StudioStyle.ink3).accessibilityHidden(true)
                        TextField("Search your words", text: $store.libraryQuery).textFieldStyle(.plain).focused($searchFocused)
                        if !store.libraryQuery.isEmpty {
                            Button("Clear search", systemImage: "xmark.circle.fill") { store.libraryQuery = "" }
                                .labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(StudioStyle.ink3)
                        }
                    }
                    .padding(.horizontal, 10).frame(width: 300, height: 30)
                    .background(StudioStyle.surface, in: .rect(cornerRadius: 8))
                    .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(searchFocused || !store.libraryQuery.isEmpty ? StudioStyle.ink3 : StudioStyle.line) }
                }
            }.padding(.horizontal, 20).frame(height: 52)

            if emptyLibrary {
                LibraryEmptyState()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Library").font(.system(size: 26, weight: .semibold)).tracking(-0.4).foregroundStyle(StudioStyle.ink)
                        if store.libraryQuery.isEmpty && !selection.selecting {
                            HStack(spacing: 16) {
                                LibraryStartCard(title: "Record", subtitle: "Microphone and call audio", icon: "mic.fill", prominent: true) {
                                    store.route = .capture
                                }
                                LibraryStartCard(title: "Import", subtitle: "Drop a file or choose one", icon: "arrow.down.to.line", prominent: false) {
                                    store.showImporter = true
                                }
                            }.disabled(store.busy).padding(.top, 24)
                        }
                        HStack(spacing: 12) {
                            Text(store.libraryQuery.isEmpty ? "Recent" : "\(store.totalJobs) \(store.totalJobs == 1 ? "result" : "results")")
                                .font(.system(size: 20, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                            Spacer()
                            Menu {
                                ForEach(sorts, id: \.0) { value, title in
                                    Button { store.librarySort = value } label: {
                                        if store.librarySort == value { Label(title, systemImage: "checkmark") } else { Text(title) }
                                    }
                                }
                            } label: {
                                Label(sorts.first { $0.0 == store.librarySort }?.1 ?? "Sort", systemImage: "arrow.up.arrow.down")
                            }.menuStyle(.borderlessButton).fixedSize().help("Sort")
                        }.padding(.top, 32).padding(.bottom, 10)

                        if store.jobs.isEmpty {
                            VStack(spacing: 14) {
                                Image(systemName: "magnifyingglass").font(.system(size: 20)).foregroundStyle(StudioStyle.ink3)
                                Text("No matching recordings").font(.system(size: 15, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                                Button("Clear search") { store.libraryQuery = "" }.studioButton()
                            }.frame(maxWidth: .infinity).padding(.vertical, 60)
                        } else {
                            LazyVStack(spacing: 0) {
                                ForEach(store.jobs) { job in row(job) }
                                if store.jobs.count < store.totalJobs {
                                    Button("Load more") { Task { do { try await store.refreshLibrary(loadMore: true) } catch { store.error = error.localizedDescription } } }
                                        .studioButton().padding(.top, 16)
                                }
                            }
                        }
                        if let failure = selection.failure { Text(failure).foregroundStyle(StudioStyle.record).font(.callout).padding(.top, 12) }
                    }
                    .frame(maxWidth: 1000, alignment: .leading)
                    .padding(.horizontal, 48).padding(.top, 8).padding(.bottom, 32)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay {
            if targeted && !emptyLibrary {
                VStack(spacing: 14) {
                    Image(systemName: "arrow.down.to.line").font(.system(size: 22, weight: .semibold)).foregroundStyle(StudioStyle.signalInk)
                        .frame(width: 56, height: 56).background(StudioStyle.ink, in: .circle)
                    Text("Drop to import").font(.system(size: 22, weight: .semibold))
                    Text("Audio or video file").font(.callout).foregroundStyle(StudioStyle.ink2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(StudioStyle.paper.opacity(0.92))
                .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(StudioStyle.ink, lineWidth: 2).padding(16) }
                .allowsHitTesting(false)
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard !store.busy, !store.recording.active, let url = urls.first, url.isFileURL else { return false }
            Task { await store.importFile(url) }
            return true
        } isTargeted: { targeted = $0 }
        .focusedSceneValue(\.workspaceFind, emptyLibrary ? nil : WorkspaceFindActions(find: { searchFocused = true }))
        .safeAreaInset(edge: .bottom) {
            if selection.selecting || selection.deleting {
                HStack(spacing: 14) {
                    Text("\(selection.selected.count) selected").font(.callout.weight(.semibold)).monospacedDigit()
                    Button("Select loaded") { selection.selected.formUnion(store.jobs.map(\.id)) }.studioButton(.ghost)
                    Spacer()
                    if selection.deleting { ProgressView().controlSize(.small) }
                    Button("Delete…", systemImage: "trash") { selection.propose(selection.selected) }
                        .studioButton().disabled(selection.selected.isEmpty || selection.deleting)
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(StudioStyle.surface, in: .rect(cornerRadius: 12))
                .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(StudioStyle.line) }
                .frame(maxWidth: 1000).padding(.horizontal, 48).padding(.bottom, 20)
                .disabled(selection.deleting)
                .transition(.opacity.combined(with: .offset(y: reduceMotion ? 0 : 10)))
            }
        }
        .animation(reduceMotion ? nil : StudioStyle.spring, value: selection.selecting)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: targeted)
        .task(id: store.libraryQuery + store.librarySort) {
            do { try await Task.sleep(for: .milliseconds(180)); try await store.refreshLibrary() }
            catch is CancellationError { } catch { store.error = error.localizedDescription }
        }
        .confirmationDialog("Delete \(selection.pending.count == 1 ? "this transcript" : "\(selection.pending.count) transcripts")?", isPresented: $selection.confirming, titleVisibility: .visible) {
            Button("Delete transcripts, keep recordings", role: .destructive) { Task { await delete(scope: "transcript") } }
            Button("Delete transcripts and recordings", role: .destructive) { Task { await delete(scope: "all") } }
            Button("Cancel", role: .cancel) { selection.pending.removeAll() }
        } message: { Text("This cannot be undone.") }
    }

    private func row(_ job: JobSummary) -> some View {
        let isSelected = selection.selected.contains(job.id)
        return HStack(spacing: 10) {
            if selection.selecting {
                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                    .font(.system(size: 16)).foregroundStyle(isSelected ? StudioStyle.ink : StudioStyle.ink3)
                    .accessibilityHidden(true)
            }
            Button {
                if selection.selecting { selection.toggle(job.id) } else { store.route = .job(job.id) }
            } label: { LibraryRow(job: job, selected: isSelected) }
                .buttonStyle(.plain)
                .accessibilityLabel(selection.selecting ? "Select \(job.title)" : job.title)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
        .overlay(alignment: .bottom) { Rectangle().fill(StudioStyle.line).frame(height: 1).padding(.leading, selection.selecting ? 26 : 0) }
        .contextMenu {
            Button("Open") { store.route = .job(job.id) }
            Button("Delete…", role: .destructive) { selection.propose([job.id]) }
        }.disabled(selection.deleting)
    }

    private func delete(scope: String) async {
        guard let api = store.api else { return }
        await selection.delete { id in
            try await api.mutate("jobs/\(id)", method: "DELETE", body: ["scope": scope, "confirm": true])
        }
        do { try await store.refreshLibrary() } catch { store.error = error.localizedDescription }
    }
}

struct LibraryStartCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let prominent: Bool
    let action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: icon).font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(prominent ? StudioStyle.signalInk : StudioStyle.ink)
                    .frame(width: 40, height: 40)
                    .background(prominent ? StudioStyle.ink : StudioStyle.hover, in: .circle)
                Spacer(minLength: 28)
                Text(title).font(.system(size: 20, weight: .semibold)).foregroundStyle(StudioStyle.ink)
                Text(subtitle).font(.callout).foregroundStyle(StudioStyle.ink2).padding(.top, 4)
            }
            .padding(22).frame(maxWidth: .infinity, minHeight: 168, alignment: .topLeading)
            .background(hover ? StudioStyle.hover.opacity(0.6) : StudioStyle.surface, in: .rect(cornerRadius: 16))
            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(StudioStyle.line) }
            .contentShape(.rect(cornerRadius: 16))
        }.buttonStyle(.plain).onHover { hover = $0 }
    }
}
