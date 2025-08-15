//
//  ContentView.swift
//  CSV2GPX
//
//  Created by leo on 2025.08.12.
//

import SwiftUI
import SwiftCSV
import CoreGPX

struct ContentView: View {
    let exportedFile = FileManager.default.temporaryDirectory
        .appendingPathComponent("export.gpx")
    
    enum ProcessingPhase: Int { case input, config, convert, output }
    @State var phase: ProcessingPhase = .input
    
    // input phase
    @State var showDocumentPicker = false
    @State var inputPoints: CSV<Named>? = nil
    @State var inputFilename: String? = nil
    
    // config phase
    enum PointType: Int { case tracks, waypoints }
    @State var converType: PointType = .tracks
    @State var segInterval: TimeInterval = 600 // 10 min
    @State var progress: Double = 0.0
    
    // output phase
    @State var outputFileData: Data? = nil
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()
                inputView.overlay { if phase == .convert {disablingMask}}
                Spacer()
                configView.disabled(phase == .convert || phase == .input)
                Spacer()
                outputView.overlay { if phase != .output {disablingMask}}
                Spacer()
            }
            .padding(30).padding(.vertical)
            .navigationTitle("CSV → GPX")
        }
        
        .sheet(isPresented: $showDocumentPicker) {
            DocumentPicker { tempURL in
                if let inputted = try? CSV<Named>(url: tempURL) {
                    withAnimation(.smooth) {
                        inputPoints = inputted
                        inputFilename = tempURL.lastPathComponent
                        phase = .config
                    }
                }
            }
        }
    }
    
    // - MARK: Subviews
    
    @ViewBuilder var inputView: some View {
        ZStack {
            if let name = inputFilename {
                ZStack {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(phase == .output ? Color.gray.opacity(0.3) : Color.green.opacity(0.16))
                    VStack(alignment: .center) {
                        Label("已加载文件：", systemImage: "document.fill")
                        Text(name).lineLimit(3)
                    }.font(.system(size: 24, weight: .semibold, design: .rounded)).foregroundStyle(
                        phase == .output ? .gray : .green
                    )
                    HStack {
                        Spacer()
                        VStack {
                            Image(systemName: "xmark.circle.fill").resizable()
                                .bold().scaledToFit().foregroundStyle(.gray)
                                .frame(width: 34, height: 34).padding(16)
                                .onTapGesture {
                                    withAnimation(.smooth) {
                                        phase = .input
                                        inputFilename = nil
                                        inputPoints = nil
                                        outputFileData = nil
                                    }
                                }
                            Spacer()
                        }
                    }
                }
            } else {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(style: .init(lineWidth: 5.0, lineCap: .round, dash: [16,12]))
                    .foregroundStyle(.gray).opacity(0.3)
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.16))
                    VStack(alignment: .center, spacing: 20) {
                        Label("点击导入CSV文件", systemImage: "plus.circle")
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                        HStack {
                            Label("拖放此处", systemImage: "arrow.down.document.fill")
                                .font(.system(size: 18, weight: .semibold))
                            Divider()
                            Label("外部打开", systemImage: "document.badge.plus.fill")
                                .font(.system(size: 18, weight: .semibold))
                        }.frame(height: 24)
                    }.foregroundStyle(.gray)
                }.onTapGesture { showDocumentPicker = true }.padding(16)
            }
        }.frame(height: 160)
    }
    
    @ViewBuilder var configView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20).fill(Color(UIColor.systemGray6))
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(Color.gray.opacity(0.12)).frame(height: 46)
                    HStack(spacing: 10) {
                        Picker("Point Type", selection: $converType) {
                            Text("作为轨迹").tag(PointType.tracks)
                            Text("作为航点").tag(PointType.waypoints)
                        }.pickerStyle(.segmented).padding(.leading, 10)
                        Button {
                            guard let points = inputPoints else { return }
                            phase = .convert
                            Task {
                                outputFileData = await convert(points, type: converType) { p in
                                    withAnimation(.smooth) { progress = p }
                                }
                                if let gpxData = outputFileData {
                                    try! gpxData.write(to: exportedFile, options: .noFileProtection)
                                }
                                DispatchQueue.main.async {
                                    if outputFileData != nil { phase = .output }
                                }
                            }
                        } label: {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10).fill(Color(UIColor.systemGray6))
                                RoundedRectangle(cornerRadius: 10).fill(Color.green.opacity(0.2))
                                if phase == .convert {
                                    ActivityIndicator(isAnimating: .constant(true), style: .medium)
                                } else { Text("开始") }
                            }.frame(width: 80, height: 46)
                        }.foregroundStyle(.green)
                    }
                }.padding(.horizontal)
                
                HStack(spacing: 10) {
                    Text(labelForPhase(phase)).foregroundStyle(.secondary)
                    if phase == .convert {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(UIColor.systemGray4))
                                Capsule().fill(Color.blue).frame(width: geo.size.width * progress)
                            }
                        }.frame(height: 8)
                    }
                }.padding(.horizontal)
            }
        }.frame(height: 100)
    }
    
    @ViewBuilder var outputView: some View {
        ZStack {
            if let gpxData = outputFileData {
                ZStack {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.green.opacity(0.16))
                    ShareLink(item: exportedFile) {
                        VStack {
                            Label("转换完成", systemImage: "cube.fill").padding(10)
                            Text("点击导出或按住拖动").padding(10)
                        }
                    }.font(.system(size: 24, weight: .semibold, design: .rounded)).foregroundStyle(.green)
                }.draggable(GPXTransfer(data: gpxData, fileName: "export.gpx")) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10).fill(Color.gray.opacity(0.3))
                        Image(systemName: "document.badge.plus.fill")
                            .resizable().scaledToFit().foregroundStyle(.gray).padding()
                    }.frame(width: 80, height: 80)
                }
            } else {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(style: .init(lineWidth: 5.0, lineCap: .round, dash: [16,12]))
                    .foregroundStyle(.gray).opacity(0.3)
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.1))
            }
        }.frame(height: 160)
    }
    
    func labelForPhase(_ phase: ProcessingPhase) -> String {
        switch phase {
        case .input: return "等待文件输入"
        case .config: return "确认设置后点击开始"
        case .convert: return "🤔 Parsing"
        case .output: return "完成."
        }
    }
    
    @ViewBuilder var dashedStroke: some View {
        RoundedRectangle(cornerRadius: 20)
            .stroke(style: .init(lineWidth: 5.0, lineCap: .round, dash: [16,12]))
            .foregroundStyle(.gray).opacity(0.3)
    }
    let disablingMask = Color(UIColor.systemBackground).opacity(0.5)
}

#Preview {
    ContentView()
}
