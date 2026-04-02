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
@property (nonatomic, direct) Event * __strong *events;
@property (nonatomic, direct) NSInteger eventCount;
@property (nonatomic, direct) TestClass *testClass;
@property (nonatomic, direct) SearchManager *searchManager;

@property (nonatomic, direct) Boolean isSearchActive;
@property (nonatomic, direct) NSArray<Event*> *searchEvents;

@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.testClass = [[TestClass alloc] init];
    self.searchManager = [[SearchManager alloc] init];

// MARK: - Example Code

    NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
    [dateFormatter setDateFormat:@"yyyy/MM/dd"];
    NSDate *startRange = [dateFormatter dateFromString:@"2019/01/01"];
    NSDate *endRange = [dateFormatter dateFromString:@"2029/01/01"];
    self.events = fetchEvents(startRange, endRange);

    self.eventCount = 20000;
    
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
    if (self.searchEvents.count > 0) {
        return self.searchEvents.count;
    } else {
        return self.eventCount;
    }
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"EventCell" forIndexPath:indexPath];

    Event *event;
    if (self.searchEvents.count > 0) {
        event = self.searchEvents[indexPath.row];
    } else {
        event = self.events[indexPath.row];
    }

    NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
    [dateFormatter setDateFormat:@"yyyy/MM/dd"];

    cell.textLabel.text = [NSString stringWithFormat:@"%@: %@ - %@",
                           event.title,
                           [dateFormatter stringFromDate:event.startDate],
                           [dateFormatter stringFromDate:event.endDate]];
    return cell;
}

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    [self.testClass printMe];

    if (searchText.length == 0) {
        self.searchEvents = [[NSArray alloc] init];
        [self.tableView reloadData];
    } else if (self.isSearchActive == NO) {
        [self startSearch:searchText];
    }
}

- (void)startSearch:(NSString*)text {
    self.isSearchActive = YES;

    __weak typeof(self) weakSelf = self;
    [self.searchManager searchWithText:text completion:^(NSArray<Event *> * _Nonnull events) {
        weakSelf.searchEvents = events;
        [weakSelf.tableView reloadData];
        weakSelf.isSearchActive = NO;
    }];
}

@end

