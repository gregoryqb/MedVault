import UIKit

@MainActor
protocol RecordExporting {
    /// Renders the records to a PDF in a protected temporary folder and returns its URL.
    func exportPDF(records: [MedicalRecord], generatedAt: Date) throws -> URL
    /// Deletes every temporary export (after the share sheet closes, on erase, and on lock).
    func removeTemporaryFiles()
}

/// Builds a paginated US Letter PDF of the given records.
///
/// The file is written with `.completeFileProtection` (H-TS-03) into a temporary folder that is
/// cleared after sharing. Once the user shares it, the copy is outside MedVault's protection; the
/// export screen says so.
@MainActor
struct RecordPDFExporter: RecordExporting {
    static let writeOptions: Data.WritingOptions = [.atomic, .completeFileProtection]
    private let fileManager: FileManager
    private let directory: URL

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
        self.directory = fileManager.temporaryDirectory.appending(path: "MedVaultExports", directoryHint: .isDirectory)
    }

    func exportPDF(records: [MedicalRecord], generatedAt: Date = .now) throws -> URL {
        let data = Self.renderPDF(records: records, generatedAt: generatedAt)
        do {
            try fileManager.createDirectory(
                at: directory,
                withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.complete]
            )
            let stamp = generatedAt.formatted(.iso8601.year().month().day())
            let url = directory.appending(path: "MedVault-Records-\(stamp).pdf")
            try data.write(to: url, options: Self.writeOptions)
            return url
        } catch {
            throw AppError.export
        }
    }

    func removeTemporaryFiles() {
        try? fileManager.removeItem(at: directory)
    }

    static func renderPDF(records: [MedicalRecord], generatedAt: Date) -> Data {
        let formatter = UISimpleTextPrintFormatter(attributedText: attributedText(for: records, generatedAt: generatedAt))
        let renderer = UIPrintPageRenderer()
        renderer.addPrintFormatter(formatter, startingAtPageAt: 0)

        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // US Letter, 72 dpi
        let printableRect = pageRect.insetBy(dx: 48, dy: 54)
        renderer.setValue(NSValue(cgRect: pageRect), forKey: "paperRect")
        renderer.setValue(NSValue(cgRect: printableRect), forKey: "printableRect")

        let data = NSMutableData()
        UIGraphicsBeginPDFContextToData(data, pageRect, [
            kCGPDFContextTitle as String: "MedVault Records",
            kCGPDFContextCreator as String: "MedVault",
        ])
        renderer.prepare(forDrawingPages: NSRange(location: 0, length: max(renderer.numberOfPages, 1)))
        for page in 0..<max(renderer.numberOfPages, 1) {
            UIGraphicsBeginPDFPage()
            renderer.drawPage(at: page, in: UIGraphicsGetPDFContextBounds())
        }
        UIGraphicsEndPDFContext()
        return data as Data
    }

    static func attributedText(for records: [MedicalRecord], generatedAt: Date) -> NSAttributedString {
        let text = NSMutableAttributedString()
        let title: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 22)]
        let heading: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 15)]
        let label: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: UIColor.darkGray]
        let body: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 12)]

        text.append(NSAttributedString(string: "MedVault — Medical Records\n", attributes: title))
        text.append(NSAttributedString(
            string: "Generated \(generatedAt.formatted(date: .long, time: .shortened)) · \(records.count) record(s)\n\n",
            attributes: label
        ))
        if records.isEmpty {
            text.append(NSAttributedString(string: "No records.\n", attributes: body))
        }
        for record in records {
            text.append(NSAttributedString(string: "\(record.title)\n", attributes: heading))
            text.append(NSAttributedString(
                string: "\(record.type.displayName) · \(record.date.formatted(date: .long, time: .omitted))\n",
                attributes: label
            ))
            if !record.provider.isEmpty {
                text.append(NSAttributedString(string: "Provider: \(record.provider)\n", attributes: body))
            }
            if !record.notes.isEmpty {
                text.append(NSAttributedString(string: "\(record.notes)\n", attributes: body))
            }
            text.append(NSAttributedString(string: "\n", attributes: body))
        }
        return text
    }
}
