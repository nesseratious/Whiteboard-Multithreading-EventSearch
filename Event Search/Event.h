//
//  Event.h
//  Event Search
//
//  Created by Denis Esie on 07.02.2024.
//

@import Foundation;

@interface Event : NSObject

@property (nonatomic, direct) NSString *title;
@property (nonatomic, direct) NSDate *startDate;
@property (nonatomic, direct) NSDate *endDate;

- (instancetype)initWithTitle:(NSString *)title startDate:(NSDate *)startDate endDate:(NSDate *)endDate;

@end
