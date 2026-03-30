//
//  ViewController.swift
//  Event Search
//

import UIKit

@objc(ViewController)
final class ViewController: UIViewController {

    private let tableView = UITableView(frame: .zero, style: .plain)
    private let searchBar = UISearchBar()
    private let repository: EventRepositoryProtocol
    private let searchService = EventSearchService()

    private var allEvents: [Event] = []
    private var displayedEvents: [Event] = []
    private var hasLoadedInitialEvents = false
    private var searchGeneration = 0

    // MARK: Pagination state
    private var pastBoundary: Date = .distantPast
    private var futureBoundary: Date = .distantFuture
    private var isLoadingPast = false
    private var isLoadingFuture = false
    private let paginationThreshold: CGFloat = 200

    private var isSearchActive: Bool {
        !(searchBar.text?.isEmpty ?? true)
    }

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy/MM/dd"
        return f
    }()

    init(repository: EventRepositoryProtocol = EventRepository()) {
        self.repository = repository
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        self.repository = EventRepository()
        super.init(coder: coder)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupSearchBar()
        setupTableView()
    }

    // MARK: - Setup

    private func setupSearchBar() {
        searchBar.delegate = self
        searchBar.placeholder = "Search"
        navigationItem.titleView = searchBar
    }

    private func setupTableView() {
        tableView.frame = view.bounds
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "EventCell")
        view.addSubview(tableView)
    }

    // MARK: - Initial Load

    private func loadInitialEventsIfNeeded() {
        guard !hasLoadedInitialEvents else { return }
        hasLoadedInitialEvents = true

        let calendar = Calendar.current
        let now = Date()
        pastBoundary = calendar.date(byAdding: .year, value: -5, to: now)!
        futureBoundary = calendar.date(byAdding: .year, value: 5, to: now)!

        allEvents = repository.loadEvents(from: pastBoundary, to: futureBoundary)
        displayedEvents = allEvents
        tableView.reloadData()
    }

    // MARK: - Pagination

    private func loadPastEventsIfNeeded() {
        guard !isSearchActive, !isLoadingPast else { return }
        isLoadingPast = true

        let calendar = Calendar.current
        let newStart = calendar.date(byAdding: .year, value: -10, to: pastBoundary)!
        let newEnd = pastBoundary
        pastBoundary = newStart

        DispatchQueue.global(qos: .userInitiated).async {
            let newEvents = self.repository.loadEvents(from: newStart, to: newEnd)

            DispatchQueue.main.async {
                self.prependEvents(newEvents)
                self.isLoadingPast = false
            }
        }
    }

    private func loadFutureEventsIfNeeded() {
        guard !isSearchActive, !isLoadingFuture else { return }
        isLoadingFuture = true

        let calendar = Calendar.current
        let newStart = futureBoundary
        let newEnd = calendar.date(byAdding: .year, value: 10, to: futureBoundary)!
        futureBoundary = newEnd

        DispatchQueue.global(qos: .userInitiated).async {
            let newEvents = self.repository.loadEvents(from: newStart, to: newEnd)

            DispatchQueue.main.async {
                self.appendEvents(newEvents)
                self.isLoadingFuture = false
            }
        }
    }

    private func prependEvents(_ newEvents: [Event]) {
        guard !newEvents.isEmpty else { return }
        allEvents = newEvents + allEvents
        displayedEvents = allEvents

        let indexPaths = (0..<newEvents.count).map { IndexPath(row: $0, section: 0) }
        let heightBefore = tableView.contentSize.height

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        tableView.insertRows(at: indexPaths, with: .none)
        tableView.layoutIfNeeded()
        tableView.contentOffset.y += tableView.contentSize.height - heightBefore
        CATransaction.commit()
    }

    private func appendEvents(_ newEvents: [Event]) {
        guard !newEvents.isEmpty else { return }
        let insertStart = allEvents.count
        allEvents = allEvents + newEvents
        displayedEvents = allEvents

        let indexPaths = (insertStart..<allEvents.count).map { IndexPath(row: $0, section: 0) }
        tableView.insertRows(at: indexPaths, with: .none)
    }

    // MARK: - Search

    private func performSearch(query: String) {
        guard !query.isEmpty else {
            displayedEvents = allEvents
            tableView.reloadData()
            return
        }

        searchGeneration += 1
        let generation = searchGeneration
        let events = allEvents

        DispatchQueue.global(qos: .userInitiated).async {
            let results = self.searchService.search(query: query, in: events)

            DispatchQueue.main.async {
                guard generation == self.searchGeneration else { return }
                self.displayedEvents = results
                self.tableView.reloadData()
                self.scrollToClosestToToday()
            }
        }
    }

    // MARK: - Scroll

    private func scrollToClosestToToday() {
        guard !displayedEvents.isEmpty else { return }
        let now = Date()
        let index = displayedEvents.enumerated()
            .min { abs($0.element.startDate.timeIntervalSince(now)) < abs($1.element.startDate.timeIntervalSince(now)) }!
            .offset
        tableView.scrollToRow(at: IndexPath(row: index, section: 0), at: .middle, animated: true)
    }
}

// MARK: - UITableViewDataSource

extension ViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        displayedEvents.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "EventCell", for: indexPath)
        let event = displayedEvents[indexPath.row]
        cell.textLabel?.text = "\(event.title!): \(dateFormatter.string(from: event.startDate!)) - \(dateFormatter.string(from: event.endDate!))"
        return cell
    }
}

// MARK: - UITableViewDelegate / UIScrollViewDelegate

extension ViewController: UITableViewDelegate {

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard hasLoadedInitialEvents else { return }

        let offset = scrollView.contentOffset.y
        let contentHeight = scrollView.contentSize.height
        let frameHeight = scrollView.frame.height

        if offset < paginationThreshold {
            loadPastEventsIfNeeded()
        }

        if offset > contentHeight - frameHeight - paginationThreshold {
            loadFutureEventsIfNeeded()
        }
    }
}

// MARK: - UISearchBarDelegate

extension ViewController: UISearchBarDelegate {

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        loadInitialEventsIfNeeded()
        performSearch(query: searchText)
    }
}
