//
//  EventRetriever.swift
//  Event_Search
//
//  Created by krizhanovskii on 8/4/26.
//

import Foundation

@objcMembers
final class EventRetriever: NSObject {

    static func getInitialEvents() -> [Event] {
        let calendar = Calendar.current

        guard
            let today = Date() as Date?,
            let from = calendar.date(byAdding: .year, value: -5, to: today),
            let to = calendar.date(byAdding: .year, value: 5, to: today),
            let pointerFrom = fetchEvents(from, today),
            let pointerTo = fetchEvents(today, to)
        else {
            return []
        }

        defer {
            free(pointerFrom)
            free(pointerTo)
        }

        let fromEvents = Array(UnsafeBufferPointer(start: pointerFrom, count: 10_000)).compactMap { $0 }
        let toEvents = Array(UnsafeBufferPointer(start: pointerTo, count: 10_000)).compactMap { $0 }

        return fromEvents + toEvents
    }

    static func getEvents(before: Date) -> [Event] {
        return []
    }

    static func getEvents(after: Date) -> [Event] {
        return []
    }

 }
