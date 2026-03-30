//
//  EventRepository.swift
//  Event Search
//

import Foundation

extension Event: @unchecked Sendable {}

protocol EventRepositoryProtocol {
    func loadEvents(from startDate: Date, to endDate: Date) -> [Event]
}

final class EventRepository: EventRepositoryProtocol {
    func loadEvents(from startDate: Date, to endDate: Date) -> [Event] {
        guard let buffer = fetchEvents(startDate, endDate) else { return [] }
        return (0..<10_000).compactMap { buffer[$0] }
    }
}
