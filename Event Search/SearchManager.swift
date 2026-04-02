//
//  SearchManager.swift
//  Event_Search
//
//  Created by Anton on 02.04.2026.
//

import Foundation

final class Storage {
    private var events: [Event] = []
    private let lock = NSLock()

    func clear() {
        lock.lock()
        defer { lock.unlock() }
        events.removeAll()
    }

    func append(_ events: [Event]) {
        lock.lock()
        defer { lock.unlock() }
        self.events.append(contentsOf: events)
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
    private let lock = NSLock()

    @objc override init() {
//        self.allEvents = events


//        let events: UnsafeMutablePointer<Event?> = fetchEvents(startDate, endDate)// as? UnsafeMutablePointer<Event>
//        let buffer = UnsafeMutableBufferPointer(start: events, count: 10000)
//        let array = Array(buffer)
//        print(array.first??.title)
    }

    @objc func search(text: String, completion: (([Event]) -> Void)?) {

        let startDate = self.calendar.date(byAdding: .year, value: -5, to: date)
        let endDate = self.calendar.date(byAdding: .year, value: 5, to: date)
        guard let startDate, let endDate else {
            completion?([])
            return
        }

        storage.clear()

        var currentDate = startDate
        var nextDate = startDate
        while nextDate != nil, currentDate < endDate {

            let date = self.calendar.date(byAdding: .year, value: 2, to: currentDate)
            if let nextDate {
                startSearch(startDate: currentDate, endDate: nextDate, text: text)
                currentDate = nextDate
            } else {
                nextDate = date
            }
        }

        group.notify(queue: .main) { [weak self] in
            guard let self else { return }
            completion?(storage.getEvents())
            print("finish")
        }
    }

    func startSearch(startDate: Date, endDate: Date, text: String) {
        group.enter()

        queue.async { [weak self] in
            let events: UnsafeMutablePointer<Event?> = fetchEvents(startDate, endDate)
            let buffer = UnsafeMutableBufferPointer(start: events, count: 10000)
            let bufferArray = Array(buffer)

            let filterArray = bufferArray.filter { event in
                if let event, event.title.contains(text.lowercased()) {
                    return true
                }
                return false
            }
            let array: [Event] = filterArray.compactMap(\.self)
            self?.storage.append(array)

            self?.group.leave()
        }
    }

}
