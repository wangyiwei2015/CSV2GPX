//
//  ContentView+Converting.swift
//  CSV2GPX
//
//  Created by leo on 2025.08.15.
//

import SwiftUI
import SwiftCSV
import CoreGPX

extension ContentView {
    func convert(_ csv: CSV<Named>, type: PointType, progress: @escaping (Double) -> Void) async -> Data? {
        //Verify
        guard csv.header.contains(["dataTime"]),
            csv.header.contains(["longitude"]),
            csv.header.contains(["altitude"])
        else { print("err"); return nil }
        //let first = csv.rows.first!
        let gpxRoot = GPXRoot(creator: "com.wyw.csv2gpx")
        let gpxTrack = GPXTrack()
        var trackPoints = [[GPXTrackPoint]]()
        var currentSeg = [GPXTrackPoint]()
        var processedCount = 0
        let chekcpoint = csv.rows.count / 50
        switch type {
        case .tracks:
            for id in 1..<csv.rows.count {
                processedCount += 1
                if processedCount % chekcpoint == 0 {
                    DispatchQueue.main.async {
                        progress(Double(processedCount) / Double(csv.rows.count))
                    }
                }
                let timestamp = Double(csv.rows[id]["dataTime"] ?? "0") ?? 0
                let last = Double(csv.rows[id - 1]["dataTime"] ?? "0") ?? 0
                guard timestamp > 0, last > 0 else { continue }
                let longitude = Double(csv.rows[id]["longitude"] ?? "0")
                let latitude = Double(csv.rows[id]["latitude"] ?? "0")
                let altitude = Double(csv.rows[id]["altitude"] ?? "0")
                let point = GPXTrackPoint(latitude: latitude, longitude: longitude)
                if altitude != 0 { point.elevation = altitude }
                point.time = Date(timeIntervalSince1970: timestamp)
                if abs(timestamp - last) < segInterval {
                    currentSeg.append(point)
                } else if !currentSeg.isEmpty {
                    trackPoints.append(currentSeg)
                    currentSeg = []
                }
            }
            DispatchQueue.main.async { progress(1.0) }
            for track in trackPoints {
                let seg = GPXTrackSegment(points: track)
                gpxTrack.add(trackSegment: seg)
            }
            gpxRoot.add(track: gpxTrack)
            
        case .waypoints:
            for id in 0..<csv.rows.count {
                processedCount += 1
                if processedCount % chekcpoint == 0 {
                    DispatchQueue.main.async {
                        progress(Double(processedCount) / Double(csv.rows.count))
                    }
                }
                let timestamp = Double(csv.rows[id]["dataTime"] ?? "0") ?? 0
                guard timestamp > 0 else { continue }
                let longitude = Double(csv.rows[id]["longitude"] ?? "0")
                let latitude = Double(csv.rows[id]["latitude"] ?? "0")
                let altitude = Double(csv.rows[id]["altitude"] ?? "0")
                let wp = GPXWaypoint(latitude: latitude, longitude: longitude)
                if altitude != 0 { wp.elevation = altitude }
                wp.time = Date(timeIntervalSince1970: timestamp)
                gpxRoot.add(waypoint: wp)
            }
            DispatchQueue.main.async { progress(1.0) }
        }
        
        return gpxRoot.gpx().data(using: .utf8)
    }
}
