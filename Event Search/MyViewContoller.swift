//
//  MyViewController.swift
//  Event_Search
//
//  Created by Maksym Matvieiev on 04.03.2026.
//

import UIKit

final class MyViewController: UIViewController {
    
    private var tableView: UITableView!
    private var searchBar: UISearchBar!
    private var allEvents: [Event] = []
    private var filteredEvents: [Event] = []
    private var didStartSearch = false
    private var searchRequestID = 0
    private var lastSearchQuery = ""
    private var searchDebounceWorkItem: DispatchWorkItem?

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy/MM/dd"
        return formatter
    }()

    override func viewDidLoad() {
        super.viewDidLoad()

        searchBar = UISearchBar(frame: .zero)
        searchBar.delegate = self
        searchBar.placeholder = "Search"
        navigationItem.titleView = searchBar

        tableView = UITableView(frame: view.bounds, style: .plain)
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "EventCell")

        view.addSubview(tableView)
    }

    // MARK: Private
    
    private func processSearchInput(query: String) {        
        if !didStartSearch && !query.isEmpty {
            didStartSearch = true
            fetchInitialEvents()
            return
        }

        applyFiltering(query: query)
    }

    private func fetchInitialEvents() {
        let calendar = Calendar.current
        let now = Date()
        
        guard
            let startDate = calendar.date(byAdding: .year, value: -5, to: now),
            let endDate = calendar.date(byAdding: .year, value: 5, to: now)
            else { return }

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            let events = fetchEvents(startDate, endDate)
            let capacity = 10000
            var result: [Event] = []
            result.reserveCapacity(capacity)

            for index in 0..<capacity {
                if let event = events?[index] {
                    result.append(event)
                }
            }

            self.allEvents = result
        }
    }

    private func applyFiltering(query: String) {
        searchRequestID += 1
        let requestID = searchRequestID

        if query.isEmpty {
            filteredEvents = allEvents
            tableView.reloadData()
            return
        }


        let threadsCount = max(2, ProcessInfo.processInfo.activeProcessorCount) // concurrentPerform
        let chunkSize = max(1, (allEvents.count + threadsCount - 1) / threadsCount)

        let group = DispatchGroup()
        let globalQueue = DispatchQueue.global(qos: .userInitiated)
        let lock = NSLock()

        let totalEvents = allEvents
        var chunks = Array(repeating: [Event](), count: threadsCount)

        for chunkIndex in 0..<threadsCount {
            let start = chunkIndex * chunkSize
            let end = min(start + chunkSize, totalEvents.count)
            
            group.enter()

            globalQueue.async {
                var results: [Event] = []
                results.reserveCapacity(end - start)

                for index in start..<end {
                    let event = totalEvents[index]
                    
                    if let _ = event.title.range(of: query, options: .caseInsensitive) {
                        results.append(event)
                    }
                }

                lock.lock()
                chunks[chunkIndex] = results
                lock.unlock()
                group.leave()
            }
        }

        group.notify(queue: .main) { [weak self] in
            guard let self, self.searchRequestID == requestID else { return }

            self.filteredEvents = chunks.flatMap { $0 }
            self.tableView.reloadData()
            self.scrollToTodayEvent()
        }
    }
    
    private func scrollToTodayEvent() {
        guard !filteredEvents.isEmpty else { return }

        let now = Date()
        var cellIndex = 0
        var minDistance = abs(filteredEvents[0].startDate.timeIntervalSince(now))

        for i in 0..<filteredEvents.count {
            let distance = abs(filteredEvents[i].startDate.timeIntervalSince(now))
            if distance < minDistance {
                minDistance = distance
                cellIndex = i
            }
        }

        let indexPath = IndexPath(row: cellIndex, section: 0)

        DispatchQueue.main.async { [weak self] in
            guard let self, self.tableView.numberOfRows(inSection: 0) > cellIndex else { return }

            self.tableView.scrollToRow(at: indexPath, at: .top, animated: true)
        }
    }
}

extension MyViewController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredEvents.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "EventCell", for: indexPath)
        let event = filteredEvents[indexPath.row]
        cell.textLabel?.text = event.title + ": " + dateFormatter.string(from: event.startDate) + " - " + dateFormatter.string(from: event.endDate)

        return cell
    }
}

extension MyViewController: UISearchBarDelegate {
    
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        lastSearchQuery = query
        searchDebounceWorkItem?.cancel()
        
        let workItem = DispatchWorkItem { [weak self] in
            self?.processSearchInput(query: query)
        }
        
        searchDebounceWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2, execute: workItem)
    }
}
