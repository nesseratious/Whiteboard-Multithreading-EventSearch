//
//  SearchEventsEngine.swift
//  Event_Search
//
//  Created by krizhanovskii on 8/4/26.
//

import Foundation

@objcMembers
final class SearchEventsEngine: NSObject {

    private let events: [Event]
    let debouncer = Debouncer(delay: 1)

    @objc init(events: [Event]) {
        self.events = events
    }

    @objc func search(query: String,
                      completion: @escaping ([Event]) -> Void) {
        debouncer.call { [weak self] in
            guard let self else {
                return
            }
            speedSearch(query: query, completion: completion)
        }
    }

    // Binary Search
    @objc func indexOfClosestDateToToday(from events: [Event]) -> Int {
        guard !events.isEmpty else { return -1 }

        let target = Calendar.current.startOfDay(for: Date())

        var left = 0
        var right = events.count - 1

        while left <= right {
            let mid = (left + right) / 2
            let midDate = Calendar.current.startOfDay(for: events[mid].startDate)

            if midDate == target {
                return mid
            } else if midDate < target {
                left = mid + 1
            } else {
                right = mid - 1
            }
        }

        if left >= events.count {
            return events.count - 1
        }
        if right < 0 {
            return -1
        }

        let leftDate = Calendar.current.startOfDay(for: events[left].startDate)
        let rightDate = Calendar.current.startOfDay(for: events[right].startDate)

        let targetTime = target.timeIntervalSince1970

        let leftDiff = abs(leftDate.timeIntervalSince1970 - targetTime)
        let rightDiff = abs(rightDate.timeIntervalSince1970 - targetTime)

        return leftDiff < rightDiff ? left : right
    }

    // search by chunks
    private func speedSearch(query: String,
                              completion: @escaping ([Event]) -> Void) {
        guard !query.isEmpty else {
            completion(events)
            return
        }

        let chunkSize = max(1, events.count / 4)
        let chunks = stride(from: 0, to: events.count, by: chunkSize).map {
            Array(events[$0..<min($0 + chunkSize, events.count)])
        }
        var slotted: [[Event]] = Array(repeating: [], count: chunks.count)

        let queue = DispatchQueue(label: "searchEngine_query", attributes: .concurrent)
        let group = DispatchGroup()
        let lock = NSLock()

        for (index, chunk) in chunks.enumerated() {
            group.enter()
            queue.async {
                let filtered = chunk.filter {
                    $0.title.localizedCaseInsensitiveContains(query)
                }
                lock.lock()
                slotted[index] = filtered
                lock.unlock()

                group.leave()
            }
        }

        group.notify(queue: .main) {
            completion(slotted.flatMap { $0 })
        }
    }
}

extension Event: @unchecked Sendable {}
