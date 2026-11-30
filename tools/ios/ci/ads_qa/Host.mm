// Simulator-only host for the same native bridge as the distributed game.
#import <UIKit/UIKit.h>
#import <GoogleMobileAds/GoogleMobileAds.h>
#import <UserMessagingPlatform/UserMessagingPlatform.h>

extern "C" void vw_ads_command(const char *, int64_t, int32_t,
                               void (*)(const char *, int64_t, int32_t));
static NSMutableDictionary *events;
static UILabel *status;
static NSString *format;

static void record(NSString *key, NSNumber *value) {
    events[key] = value;
    NSData *json = [NSJSONSerialization dataWithJSONObject:events options:0 error:nullptr];
    [json writeToFile:[NSTemporaryDirectory() stringByAppendingPathComponent:@"ads-qa.json"] atomically:YES];
    status.text = key;
}

static void receive(const char *name, int64_t token, int32_t value) {
    NSString *event = [NSString stringWithUTF8String:name];
    record(event, @(value));
    if ([event isEqual:@"consent"]) {
        record(@"ump_status", @(UMPConsentInformation.sharedInstance.consentStatus));
        record(@"permitted", @((token & 1) != 0));
        if (value == 0 && (token & 1) && ![format isEqual:@"eea"])
            vw_ads_command("initialize", 0, 0, receive);
    } else if ([event isEqual:@"ready"]) {
        if ([format isEqual:@"banner"]) vw_ads_command("banner", 1, 0, receive);
        if ([format isEqual:@"inter"]) vw_ads_command("load_inter", 1, 0, receive);
        if ([format isEqual:@"reward"]) vw_ads_command("load_reward", 1, 0, receive);
    } else if ([event isEqual:@"banner"] && value > 0) {
        vw_ads_command("confirm_banner", token, value, receive);
        dispatch_async(dispatch_get_main_queue(), ^{
            for (UIView *child in status.superview.subviews) {
                if ([child isKindOfClass:GADBannerView.class] && child.window && !child.hidden && child.frame.size.height > 0)
                    record(@"banner_visible", @1);
            }
        });
    } else if ([event isEqual:@"inter_loaded"]) {
        vw_ads_command("show_inter", token, 0, receive);
    } else if ([event isEqual:@"reward_loaded"]) {
        vw_ads_command("show_reward", token, 0, receive);
    }
}

@interface VWQAScene : UIResponder<UIWindowSceneDelegate>
@property(nonatomic,strong) UIWindow *window;
@property(nonatomic) BOOL started;
@end
@implementation VWQAScene
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    UIViewController *root = [[UIViewController alloc] init];
    self.window.rootViewController = root;
    status = [[UILabel alloc] initWithFrame:CGRectMake(15, 120, 330, 80)];
    status.accessibilityIdentifier = @"qa-status";
    [root.view addSubview:status];
    [self.window makeKeyAndVisible];
}
- (void)sceneDidBecomeActive:(UIScene *)scene {
    if (self.started) return;
    self.started = YES;
    NSArray *args = NSProcessInfo.processInfo.arguments;
    format = @"eea";
    for (NSString *key in @[@"banner", @"inter", @"reward"]) {
        if ([args containsObject:[@"--" stringByAppendingString:key]]) format = key;
    }
    events = [NSMutableDictionary dictionary];
    record(@"started", @1);
    vw_ads_command("consent", 0, 0, receive);
}
@end

@interface VWQAApp : UIResponder<UIApplicationDelegate>
@end
@implementation VWQAApp
@end
int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(VWQAApp.class)); }
}
