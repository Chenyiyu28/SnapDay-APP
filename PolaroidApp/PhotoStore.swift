//
//  PhotoStore.swift
//  PolaroidApp
//
//  Created by Codex on 2026/5/22.
//

import Foundation
import UIKit

struct PhotoStore {
    private let calendar = Calendar.current
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    func save(_ image: UIImage, for date: Date) {
        guard let data = image.jpegData(compressionQuality: 0.88) else {
            return
        }

        do {
            try FileManager.default.createDirectory(
                at: photosDirectory,
                withIntermediateDirectories: true
            )

            let fileName = "\(UUID().uuidString).jpg"
            try data.write(to: photosDirectory.appendingPathComponent(fileName), options: .atomic)

            var index = loadIndex()
            let dateKey = Self.key(for: calendar.startOfDay(for: date))
            index[dateKey, default: []].append(fileName)
            try saveIndex(index)
        } catch {
            print("Failed to save photo: \(error)")
        }
    }

    func loadPhotosByDate() -> [Date: [UIImage]] {
        loadIndex().reduce(into: [:]) { result, entry in
            guard let date = Self.date(from: entry.key) else {
                return
            }

            let images = entry.value.compactMap { fileName -> UIImage? in
                let fileURL = photosDirectory.appendingPathComponent(fileName)
                return UIImage(contentsOfFile: fileURL.path)
            }

            if !images.isEmpty {
                result[date] = images
            }
        }
    }

    private var photosDirectory: URL {
        documentsDirectory.appendingPathComponent("SavedPhotos", isDirectory: true)
    }

    private var indexURL: URL {
        documentsDirectory.appendingPathComponent("photo-index.json")
    }

    private var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private func loadIndex() -> [String: [String]] {
        guard let data = try? Data(contentsOf: indexURL),
              let index = try? decoder.decode([String: [String]].self, from: data) else {
            return [:]
        }

        return index
    }

    private func saveIndex(_ index: [String: [String]]) throws {
        let data = try encoder.encode(index)
        try data.write(to: indexURL, options: .atomic)
    }

    private static func key(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    private static func date(from key: String) -> Date? {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: key)
    }
}
