import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

struct BackupFile: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .propertyList) { $0.data }
            .suggestedFileName("리듬 회피 기록.plist")
    }
}

struct BackupView: View {
    let onRestore: (Data) -> Void
    @State private var current = Backup()
    @State private var picksFile = false
    @State private var asksToRestore = false
    @State private var chosen: Data?
    @State private var chosenSummary = ""
    @State private var message: String?

    var body: some View {
        List {
            Section {
                Text(current.summary)
                    .accessibilityIdentifier("backup-summary")
                if let data = current.data {
                    ShareLink(
                        item: BackupFile(data: data),
                        preview: SharePreview("리듬 회피 기록", image: Image(systemName: "waveform"))
                    ) {
                        Label("기록 내보내기", systemImage: "square.and.arrow.up")
                    }
                    .accessibilityIdentifier("export-backup")
                }
            } header: {
                Text("이 휴대폰의 기록")
            } footer: {
                Text("점수, 업적, 설정이 파일 하나에 담겨요. 파일 앱에 저장하거나 새 휴대폰으로 보내세요.")
            }
            Section {
                Button {
                    picksFile = true
                } label: {
                    Label("기록 가져오기", systemImage: "square.and.arrow.down")
                }
                .accessibilityIdentifier("import-backup")
                if let message {
                    Text(message)
                        .foregroundStyle(.secondary)
                }
            } footer: {
                Text("가져오면 이 휴대폰의 지금 기록은 지워지고 파일의 기록으로 바뀌어요.")
            }
        }
        .navigationTitle("기록 옮기기")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(isPresented: $picksFile, allowedContentTypes: [.propertyList]) { result in
            read(result)
        }
        .alert("이 기록으로 바꿀까요?", isPresented: $asksToRestore) {
            Button("바꾸기", role: .destructive) {
                if let chosen {
                    onRestore(chosen)
                }
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("가져올 기록: \(chosenSummary)\n지금 기록: \(current.summary)")
        }
    }

    private func read(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else {
            return
        }
        let isScoped = url.startAccessingSecurityScopedResource()
        defer {
            if isScoped {
                url.stopAccessingSecurityScopedResource()
            }
        }
        guard let data = try? Data(contentsOf: url), let backup = Backup(data: data) else {
            message = "리듬 회피에서 내보낸 기록 파일이 아니에요"
            return
        }
        message = nil
        chosen = data
        chosenSummary = backup.summary
        asksToRestore = true
    }
}
