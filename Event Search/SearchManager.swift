//
//  SearchManager.swift
//  Event_Search
//
//  Created by Anton on 02.04.2026.
//

import Foundation

final private class Storage {
    private var events: [Event] = []
    private let lock = NSLock()

    func clear() {
        lock.lock()
        defer { lock.unlock() }
        events.removeAll()
    }

    func append(_ events: [Event], shouldSort: Bool = true) {
        lock.lock()
        defer { lock.unlock() }
        if let lastEvent = events.last,
           let firstStartDate = self.events.first?.startDate,
           lastEvent.startDate < firstStartDate {
            self.events.insert(contentsOf: events, at: 0)
        } else {
            self.events.append(contentsOf: events)
        }
    }

    func getEvents() -> [Event] {
        lock.lock()
        defer { lock.unlock() }
        return events
    }
}

@objc class SearchManager: NSObject {
    private let storage: Storage = .init()
    private(set) var isActive: Bool = false

    private let date: Date = .now
    private let calendar: Calendar = .current

    private let group = DispatchGroup()
    private let queue = DispatchQueue(label: "com.search.queue", attributes: .concurrent)
    private let searchDebounceInterval: TimeInterval
    private var timer: Timer?
    private var searchCompletion: (([Event]) -> Void)?

    @objc override init() {
        self.searchDebounceInterval = 0.3
    }

    @objc func search(query: String, completion: (([Event]) -> Void)?) {
        let startDate = calendar.date(byAdding: .year, value: -5, to: date)
        let endDate = calendar.date(byAdding: .year, value: 5, to: date)
        if !query.isEmpty, let startDate, let endDate {
            searchCompletion = completion
            schedulerDebouncer(query: query, startDate: startDate, endDate: endDate)
        } else {
            isActive = false
            cancelDebouncer()
            searchCompletion = nil
            completion?([])
        }
    }
}

// MARK: Search
private extension SearchManager {
    func search(text: String, startDate: Date, endDate: Date) {
        isActive = true
        storage.clear()

        var currentDate = startDate
        var nextDate: Date? = startDate
        while nextDate != nil, currentDate < endDate {
            let date = calendar.date(byAdding: .year, value: 2, to: currentDate)
            if let date, date < endDate {
                chunkSearch(startDate: currentDate, endDate: date, query: text)
                currentDate = date
                nextDate = date
            } else {
                nextDate = nil
            }
        }

        group.notify(queue: .main) { [weak self] in
            guard let self else { return }
            isActive = false
            searchCompletion?(storage.getEvents())
        }
    }

    func chunkSearch(startDate: Date, endDate: Date, query: String) {
        group.enter()

        queue.async {
            let events: UnsafeMutablePointer<Event> = fetchEvents(startDate, endDate)
            let buffer = UnsafeMutableBufferPointer(start: events, count: 10000)
            let bufferArray = Array(buffer)

            let filteredArray = bufferArray.filter { event in
                if event.title.lowercased().contains(query.lowercased()) {
                    return true
                }
                return false
            }
            self.storage.append(filteredArray)
            self.group.leave()
        }
    }
}

// MARK: Debounce action
extension SearchManager {
    func cancelDebouncer() {
        timer?.invalidate()
        timer = nil
    }

    func schedulerDebouncer(query: String, startDate: Date, endDate: Date) {
        cancelDebouncer()

        timer = Timer.scheduledTimer(
            withTimeInterval: searchDebounceInterval,
            repeats: false,
            block: { [weak self] _ in
                guard let self else { return }
                cancelDebouncer()
                search(text: query, startDate: startDate, endDate: endDate)
            }
        )
    }
}

