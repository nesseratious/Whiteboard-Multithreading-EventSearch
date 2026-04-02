//
//  FakeDataBase.h
//  Event Search
//
//  Created by Denis Esie on 07.02.2024.
//

@import Foundation;

@class Event;

// For the simplicity of the task we assume that this function always returns 10000 items
Event * _Nonnull __strong * _Nonnull fetchEvents(NSDate *startDate, NSDate *endDate);
