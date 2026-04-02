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
@property (nonatomic, direct) SearchManager *searchManager;

@property (nonatomic, direct) NSArray<Event*> *searchEvents;

@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];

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
    if (self.searchBar.text.length > 0) {
        return self.searchEvents.count;
    } else {
        return self.eventCount;
    }
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"EventCell" forIndexPath:indexPath];

    Event *event;
    if (self.searchBar.text.length > 0) {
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
    if (searchText.length > 0) {
        NSLog(@"start search");
        __weak typeof(self) weakSelf = self;
        [self.searchManager searchWithQuery:searchText completion:^(NSArray<Event *> * _Nonnull events) {
            weakSelf.searchEvents = events;
            [weakSelf.tableView reloadData];
            NSLog(@"end search");
        }];
    } else {
        self.searchEvents = [[NSArray alloc] init];
        [self.tableView reloadData];
    }
}

@end
