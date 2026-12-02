#if defined(__APPLE__) && defined(__OBJC__)
#import "AppDelegate.h"
#import "BO1ViewController.h"
#include "bo1_engine.h"
#include "bo1_metal_pipeline.h"

@implementation AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    BO1ViewController *rootVC = [[BO1ViewController alloc] init];
    self.window.rootViewController = rootVC;
    [self.window makeKeyAndVisible];
    return YES;
}

- (void)applicationWillResignActive:(UIApplication *)application {
    if ([self.window.rootViewController isKindOfClass:[BO1ViewController class]]) {
        [(BO1ViewController *)self.window.rootViewController pauseRenderingAndAudioForBackground];
    } else {
        BO1_Engine_HandleInterruption(1);
    }
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
    if ([self.window.rootViewController isKindOfClass:[BO1ViewController class]]) {
        [(BO1ViewController *)self.window.rootViewController pauseRenderingAndAudioForBackground];
    }
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
    if ([self.window.rootViewController isKindOfClass:[BO1ViewController class]]) {
        [(BO1ViewController *)self.window.rootViewController resumeRenderingAndAudioFromBackground];
    }
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
    if ([self.window.rootViewController isKindOfClass:[BO1ViewController class]]) {
        [(BO1ViewController *)self.window.rootViewController resumeRenderingAndAudioFromBackground];
    } else {
        BO1_Engine_HandleInterruption(0);
    }
}

- (void)applicationDidReceiveMemoryWarning:(UIApplication *)application {
    if ([self.window.rootViewController isKindOfClass:[BO1ViewController class]]) {
        [(BO1ViewController *)self.window.rootViewController handleLowMemoryWarning];
    } else {
        BO1_Engine_OnMemoryWarning();
    }
}

- (void)applicationWillTerminate:(UIApplication *)application {
    MetalRenderer_Shutdown();
    BO1_Engine_Shutdown();
}

@end
#endif
