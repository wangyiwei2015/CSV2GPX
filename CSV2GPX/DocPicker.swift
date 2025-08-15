//
//  DocPicker.swift
//  CSV2GPX
//
//  Created by leo on 2025.08.15.
//

import SwiftUI

struct DocumentPicker: UIViewControllerRepresentable {
    var onFileSelected: (_ location: URL) -> Void
    
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.commaSeparatedText])
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        var parent: DocumentPicker
        init(_ parent: DocumentPicker) { self.parent = parent }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let selectedURL = urls.first else { return }
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(selectedURL.lastPathComponent)
            try? FileManager.default.removeItem(at: tempURL)
            _ = selectedURL.startAccessingSecurityScopedResource()
            try! FileManager.default.copyItem(at: selectedURL, to: tempURL)
            selectedURL.stopAccessingSecurityScopedResource()
            parent.onFileSelected(tempURL)
        }
    }
}
