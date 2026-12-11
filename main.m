// 链接解析下载器 · iOS 版（XCPad 构建，Objective-C + UIKit）
// 设计向 Claude 应用看齐，令牌与安卓版 Theme.kt / 电脑版 theme.py 一致。

#import <UIKit/UIKit.h>
#import "Sources/Theme.h"
#import "Sources/App.h"
#import "Sources/Pages.h"

@interface LDAppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation LDAppDelegate

- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)opts {
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.rootViewController = LDHomeViewController.new;
    self.window.tintColor = LDAccent;
    [LDToast setHostView:self.window];
    [self.window makeKeyAndVisible];
    return YES;
}

- (UIInterfaceOrientationMask)application:(UIApplication *)app
    supportedInterfaceOrientationsForWindow:(UIWindow *)window {
    return UIInterfaceOrientationMaskPortrait;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([LDAppDelegate class]));
    }
}
