//
//  FakeDataBase.h
//  Event Search
//
//  Created by Denis Esie on 07.02.2024.
//

@import Foundation;

@class Event;

// For the simplicity of the task we assume that this function always returns 10000 items
Event * __strong * fetchEvents(NSDate *startDate, NSDate *endDate);
