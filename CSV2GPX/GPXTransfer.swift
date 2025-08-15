//
//  GPXTransfer.swift
//  CSV2GPX
//
//  Created by leo on 2025.08.15.
//

import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static let gpx = UTType(exportedAs: "com.topografix.gpx")
}

struct GPXTransfer: Transferable {
    let data: Data
    let fileName: String
    
    static var transferRepresentation: some TransferRepresentation {
        // 内存数据传输
        DataRepresentation(exportedContentType: .gpx) { transfer in
            return transfer.data
        }
        // 文件URL传输（不实际写磁盘，内存生成临时文件）
        FileRepresentation(exportedContentType: .gpx) { transfer in
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(transfer.fileName)
            try transfer.data.write(to: tempURL)
            return SentTransferredFile(tempURL)
        }
    }
}
