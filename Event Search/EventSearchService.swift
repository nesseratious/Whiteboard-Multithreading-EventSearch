//
//  EventSearchService.swift
//  Event Search
//

import Foundation

struct EventSearchService {

    private struct Unchecked<T>: @unchecked Sendable { let value: T }

    func search(query: String, in events: [Event]) -> [Event] {
        guard !query.isEmpty else { return events }

        let processorCount = ProcessInfo.processInfo.processorCount
        let chunkSize = max(1, events.count / processorCount)
        let chunks = stride(from: 0, to: events.count, by: chunkSize).map {
            Array(events[$0..<min($0 + chunkSize, events.count)])
        }

        var partialResults = [[Event]](repeating: [], count: chunks.count)

        partialResults.withUnsafeMutableBufferPointer { buffer in
            let sendable = Unchecked(value: buffer)
            DispatchQueue.concurrentPerform(iterations: chunks.count) { i in
                sendable.value[i] = chunks[i].filter { $0.title.localizedCaseInsensitiveContains(query) }
            }
        }

        return partialResults.flatMap { $0 }.sorted { $0.startDate < $1.startDate }
    }
}
