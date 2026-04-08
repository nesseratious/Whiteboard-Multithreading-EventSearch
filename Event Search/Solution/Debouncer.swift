//
//  Debouncer.swift
//  Event_Search
//
//  Created by krizhanovskii on 8/4/26.
//

import Foundation

final class Debouncer {

    private let queue: DispatchQueue
    private let delay: TimeInterval
    private var workItem: DispatchWorkItem?

    init(delay: TimeInterval,
         queue: DispatchQueue = .main) {
        self.delay = delay
        self.queue = queue
    }

    func call(_ block: @escaping () -> Void) {
        // отменяем предыдущий таск
        workItem?.cancel()

        let item = DispatchWorkItem(block: block)
        workItem = item

        queue.asyncAfter(deadline: .now() + delay, execute: item)
    }

    func cancel() {
        workItem?.cancel()
        workItem = nil
    }
}
