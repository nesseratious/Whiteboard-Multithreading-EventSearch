//
//  ViewController.m
//  Event Search
//
//  Created by Denis Esie on 07.02.2024.
//

#import "ViewController.h"
#import "FakeDataBase.h"
#import "Event.h"
#import "Event_Search-Swift.h"

@interface ViewController ()

@property (nonatomic, direct) UITableView *tableView;
@property (nonatomic, direct) UISearchBar *searchBar;
@property (nonatomic, strong) NSArray<Event *> *events;
@property (nonatomic, strong) SearchEventsEngine *searchEngine;

@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    
// MARK: - Example Code
    self.events = [EventRetriever getInitialEvents];
    [self scrollToClosestDayFromToday];

    self.searchEngine = [[SearchEventsEngine alloc] initWithEvents: self.events];

// MARK: Example Code -

    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectZero];
    self.searchBar.delegate = self;
    self.searchBar.placeholder = @"Search";
    self.navigationItem.titleView = self.searchBar;
    
    self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.tableView registerClass:[UITableViewCell class] forCellReuseIdentifier:@"EventCell"];
    
    [self.view addSubview:self.tableView];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.events.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"EventCell" forIndexPath:indexPath];
    
    Event *event = self.events[indexPath.row];
    
    NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
    [dateFormatter setDateFormat:@"yyyy/MM/dd"];

    cell.textLabel.text = [NSString stringWithFormat:@"%@: %@ - %@", event.title, [dateFormatter stringFromDate:event.startDate], [dateFormatter stringFromDate:event.endDate]];
    return cell;
}

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    [self.searchEngine searchWithQuery:searchText completion:^(NSArray<Event *> * _Nonnull results) {
        self.events = results;
        [self.tableView reloadData];

        [self scrollToClosestDayFromToday];
    }];
}

- (void)scrollToClosestDayFromToday {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        NSInteger row = [self.searchEngine indexOfClosestDateToTodayFrom:self.events];

        if (row >= 0 && row < self.events.count) {
            NSIndexPath *indexPath = [NSIndexPath indexPathForRow:row inSection:0];

            [self.tableView scrollToRowAtIndexPath:indexPath
                                  atScrollPosition:UITableViewScrollPositionTop
                                          animated:YES];
        }
    });
}

@end

