import SwiftUI
import AppKit

struct Backups: View {
    let store: SaveArchive
    let profile: String
    @Environment(\.dismiss) private var dismiss
    @State private var points: [SavePoint] = []
    @State private var working = false
    @State private var pending: SavePoint?
    @State private var status = ""
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Save backups").font(.title.bold())
                    Text(profile).lineLimit(1).truncationMode(.middle).foregroundStyle(Paint.muted)
                }
                Spacer()
                Button("Done") { dismiss() }.playerAction().keyboardShortcut(.cancelAction).disabled(working)
            }
            Panel {
                Row(title: "Keep a copy on this Mac", note: "ScarlettMac checks every file before saving or restoring.", icon: "internaldrive") {
                    Button("Back up now") { save() }.playerAction(primary: true).disabled(working)
                }
            }
            if points.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "clock.arrow.circlepath").font(.system(size: 34)).foregroundStyle(Paint.coral)
                    Text("No backups yet").font(.headline)
                    Text("After saving in the game, choose Back up now.").foregroundStyle(Paint.muted)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(points) { point in
                            HStack(spacing: 12) {
                                Image(systemName: point.beforeRestore ? "arrow.uturn.backward" : "tray.full")
                                    .foregroundStyle(point.beforeRestore ? Paint.lilac : Paint.mint).frame(width: 23)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(point.created.formatted(date: .abbreviated, time: .standard)).font(.headline)
                                    let kind = point.beforeRestore ? "Before restore" : "Manual"
                                    Text(kind + "  ·  " + ByteCountFormatter.string(fromByteCount: point.bytes, countStyle: .file))
                                        .font(.callout).foregroundStyle(Paint.muted)
                                }
                                Spacer()
                                Button("Show in Finder") {
                                    Task {
                                        do {
                                            let folder = try await store.reveal(point)
                                            NSWorkspace.shared.activateFileViewerSelecting([folder])
                                        } catch { failure(error) }
                                    }
                                }.playerAction()
                                Button("Restore") { pending = point }.playerAction()
                            }.padding(.vertical, 11)
                            Rule()
                        }
                    }.padding(.trailing, 10)
                }.disabled(working)
            }
            HStack(spacing: 9) {
                if working { ProgressView().controlSize(.small) }
                Text(status.isEmpty ? "Restoring keeps a backup of your current progress." : status)
                    .foregroundStyle(failed ? Paint.flame : Paint.muted).fixedSize(horizontal: false, vertical: true)
            }.frame(minHeight: 34)
        }
        .padding(26).frame(width: 620, height: 455)
        .interactiveDismissDisabled(working)
        .task { await load() }
        .alert("Restore this backup?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), presenting: pending) { point in
            Button("Cancel", role: .cancel) {}
            Button("Restore", role: .destructive) { save(point) }
        } message: { point in
            Text("Your next game will use the saves from \(point.created.formatted(date: .abbreviated, time: .standard)). Any current progress will be kept as a separate backup.")
        }
    }

    private func failure(_ error: Error) {
        failed = true
        status = error.localizedDescription
    }

    private func load() async {
        do { points = try await store.list() } catch { failure(error) }
    }

    private func save(_ point: SavePoint? = nil) {
        guard !working else { return }
        working = true
        failed = false
        status = "Verifying save files"
        Task {
            defer { working = false }
            do {
                let saved = try await store.save(restoring: point)
                status = point == nil ? "Backup verified." : (saved.beforeRestore ? "Restored. Your previous progress is saved below." : "Restored and verified.")
                await load()
            } catch { failure(error) }
        }
    }
}
