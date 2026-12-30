import CoreTransferable
import UniformTypeIdentifiers

struct RunFile: Transferable {
    private struct EmptyRun: Error {}

    let run: SharedRun

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .propertyList) { file in
            guard let data = file.run.data else {
                throw EmptyRun()
            }
            return data
        }
        .suggestedFileName("리듬 회피 한 판.plist")
    }
}
