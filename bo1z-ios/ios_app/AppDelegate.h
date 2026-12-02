#pragma once

#if defined(__APPLE__) && defined(__OBJC__)
#import <UIKit/UIKit.h>

@interface AppDelegate : UIResponder <UIApplicationDelegate>

@property (strong, nonatomic) UIWindow *window;

@end
#endif
