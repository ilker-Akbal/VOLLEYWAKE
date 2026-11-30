#import <UIKit/UIKit.h>
#include <stdint.h>
#include <math.h>

typedef void (*VWEvent)(const char *, int64_t, int32_t);

#if VOLLEY_ADS
#import <os/log.h>
#import <GoogleMobileAds/GoogleMobileAds.h>
#import <UserMessagingPlatform/UserMessagingPlatform.h>
#import <AppTrackingTransparency/AppTrackingTransparency.h>

static NSString *setting(NSString *key) {
    return [NSBundle.mainBundle objectForInfoDictionaryKey:key];
}

static int32_t adError(NSError *error) {
    if (error == nil) return -1;
    return [error.domain isEqualToString:GADErrorDomain] ? (int32_t)error.code : -3;
}

static void adDiagnostic(const char *stage, int32_t value) {
    static os_log_t log;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ log = os_log_create("com.gerigonder.arcade", "Ads"); });
    os_log_info(log, "%{public}s %{public}d", stage, value);
}

static UIViewController *presenter(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState != UISceneActivationStateForegroundActive) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (!window.isKeyWindow) continue;
            UIViewController *view = window.rootViewController;
            while (view.presentedViewController) view = view.presentedViewController;
            return view;
        }
    }
    return nil;
}

@interface VWAds : NSObject<GADFullScreenContentDelegate,GADBannerViewDelegate>
@property(nonatomic) VWEvent callback;
@property(nonatomic) BOOL ready;
@property(nonatomic) BOOL starting;
@property(nonatomic) BOOL stopped;
@property(nonatomic) BOOL awaitingConsentForm;
@property(nonatomic) BOOL presentingConsent;
@property(nonatomic) BOOL awaitingTracking;
@property(nonatomic) BOOL trackingAuthorized;
@property(nonatomic) int64_t rt, it, bt;
@property(nonatomic) int32_t reserved;
@property(nonatomic,strong) GADRewardedAd *reward;
@property(nonatomic,strong) GADInterstitialAd *inter;
@property(nonatomic,strong) GADBannerView *banner;
- (void)command:(NSString *)action token:(int64_t)t value:(int32_t)v;
@end

@implementation VWAds
- (instancetype)init {
    if ((self = [super init])) {
        self.rt = self.it = self.bt = -1;
        [self updateAdPrivacy];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(becameActive:) name:UIApplicationDidBecomeActiveNotification object:nil];
    }
    return self;
}
- (void)updateAdPrivacy {
    BOOL authorized = [setting(@"VolleyUsesTracking") boolValue] &&
        ATTrackingManager.trackingAuthorizationStatus == ATTrackingManagerAuthorizationStatusAuthorized;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if (authorized) {
        // Remove this publisher override. UMP still controls regional consent.
        [defaults removeObjectForKey:@"gad_has_consent_for_cookies"];
    } else {
        // Use Google's limited ads path without local identifiers for ad measurement.
        [defaults setInteger:0 forKey:@"gad_has_consent_for_cookies"];
    }
    BOOL revoked = self.trackingAuthorized && !authorized;
    self.trackingAuthorized = authorized;
    if (!revoked) return;

    int64_t bannerToken = self.bt, rewardToken = self.rt, interToken = self.it;
    [self dropBanner];
    self.reward.fullScreenContentDelegate = nil;
    self.inter.fullScreenContentDelegate = nil;
    self.reward = nil;
    self.inter = nil;
    self.rt = self.it = -1;
    if (bannerToken >= 0) [self emit:"banner" token:bannerToken value:0];
    if (rewardToken >= 0) [self emit:"reward_failed" token:rewardToken value:-1];
    if (interToken >= 0) [self emit:"inter_failed" token:interToken value:-1];
}
- (void)beginAdsAfterTrackingDecision {
    if (self.stopped || !self.awaitingTracking) return;
    if (ATTrackingManager.trackingAuthorizationStatus != ATTrackingManagerAuthorizationStatusNotDetermined) {
        self.awaitingTracking = NO;
        [self initializeAds];
        return;
    }
    if (!presenter()) return;
    self.awaitingTracking = NO;
    [ATTrackingManager requestTrackingAuthorizationWithCompletionHandler:^(ATTrackingManagerAuthorizationStatus status) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self initializeAds]; });
    }];
}
- (void)becameActive:(NSNotification *)note {
    [self updateAdPrivacy];
    [self presentPendingConsent:0];
    [self beginAdsAfterTrackingDecision];
}
- (void)presentPendingConsent:(int)attempt {
    if (self.stopped || !self.awaitingConsentForm || self.presentingConsent) return;
    UIViewController *view = presenter();
    if (!view) {
        if (attempt < 12) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 250 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ [self presentPendingConsent:attempt + 1]; });
        } else {
            [self consented:[NSError errorWithDomain:@"VolleyPresenter" code:-4 userInfo:nil]];
        }
        return;
    }
    self.awaitingConsentForm = NO;
    self.presentingConsent = YES;
    [UMPConsentForm loadAndPresentIfRequiredFromViewController:view completionHandler:^(NSError *error) {
        self.presentingConsent = NO;
        [self consented:error];
    }];
}
- (void)emit:(const char *)event token:(int64_t)t value:(int32_t)v {
    if (!self.stopped && self.callback) self.callback(event,t,v);
}
- (void)consented:(NSError *)error {
    UMPConsentInformation *info = UMPConsentInformation.sharedInstance;
    int flags = (info.canRequestAds ? 1 : 0) | (info.privacyOptionsRequirementStatus == UMPPrivacyOptionsRequirementStatusRequired ? 2 : 0);
    adDiagnostic("ump_status", (int32_t)info.consentStatus);
    adDiagnostic("ump_can_request", (int32_t)info.canRequestAds);
    if (error) adDiagnostic("ump_error", (int32_t)error.code);
    [self emit:"consent" token:flags value:(int32_t)error.code];
}
- (GADRequest *)request {
    GADRequest *request = [GADRequest request];
    GADExtras *extras = [[GADExtras alloc] init];
    extras.additionalParameters = @{@"npa": @"1"};
    [request registerAdNetworkExtras:extras];
    return request;
}
- (BOOL)canLoad { return self.ready && !self.stopped && UMPConsentInformation.sharedInstance.canRequestAds; }
- (void)dropBanner {
    self.banner.delegate = nil; [self.banner removeFromSuperview]; self.banner = nil; self.reserved = 0; self.bt = -1;
}
- (void)initializeAds {
    if (self.stopped || !UMPConsentInformation.sharedInstance.canRequestAds) { self.starting = NO; [self consented:nil]; return; }
    [self updateAdPrivacy];
    GADMobileAds *sdk = GADMobileAds.sharedInstance;
    [sdk disableMediationInitialization];
    [sdk.requestConfiguration setPublisherFirstPartyIDEnabled:NO];
    sdk.requestConfiguration.publisherPrivacyPersonalizationState = GADPublisherPrivacyPersonalizationStateDisabled;
    [sdk startWithCompletionHandler:^(GADInitializationStatus *status) {
        adDiagnostic("sdk_initialized", 1);
        self.starting = NO; self.ready = YES; [self emit:"ready" token:0 value:0];
    }];
}
- (void)command:(NSString *)action token:(int64_t)t value:(int32_t)v {
    [self updateAdPrivacy];
    UIViewController *view = presenter();
    UMPConsentInformation *info = UMPConsentInformation.sharedInstance;
    if ([action isEqual:@"stop"]) {
        self.stopped = YES; self.callback = nil; [self dropBanner]; self.reward.fullScreenContentDelegate = nil;
        self.inter.fullScreenContentDelegate = nil; self.reward = nil; self.inter = nil; return;
    }
    if ([action isEqual:@"consent"]) {
        UMPRequestParameters *parameters = [[UMPRequestParameters alloc] init];
#if defined(VOLLEY_ADS_QA)
#if !TARGET_OS_SIMULATOR
#error The ads acceptance fixture requires an iOS Simulator.
#endif
        NSCAssert([NSBundle.mainBundle.bundleIdentifier isEqual:@"com.gerigonder.arcade.adsqa"], @"Isolated test bundle required");
        UMPDebugSettings *debug = [[UMPDebugSettings alloc] init];
        debug.geography = [NSProcessInfo.processInfo.arguments containsObject:@"--eea"] ? UMPDebugGeographyEEA : UMPDebugGeographyOther;
        parameters.debugSettings = debug;
        [info reset];
#endif
        [info requestConsentInfoUpdateWithParameters:parameters completionHandler:^(NSError *error) {
            if (self.stopped) return;
            if (error) { [self consented:error]; return; }
            self.awaitingConsentForm = YES;
            [self presentPendingConsent:0];
        }]; return;
    }
    if ([action isEqual:@"privacy"]) {
        if (!view) { [self consented:[NSError errorWithDomain:@"VolleyAds" code:1 userInfo:nil]]; return; }
        [UMPConsentForm presentPrivacyOptionsFormFromViewController:view completionHandler:^(NSError *error) { [self consented:error]; }]; return;
    }
    if ([action isEqual:@"initialize"]) {
        if (!info.canRequestAds) { [self consented:nil]; return; }
        if (self.ready) { [self emit:"ready" token:0 value:0]; return; }
        if (self.starting) return;
        self.starting = YES;
        if ([setting(@"VolleyUsesTracking") boolValue]) {
            self.awaitingTracking = YES;
            [self beginAdsAfterTrackingDecision];
        } else {
            [self initializeAds];
        }
        return;
    }
    if ([action isEqual:@"drop_banner"]) { [self dropBanner]; return; }
    if ([action isEqual:@"drop_reward"]) { if (self.rt == t) { self.rt = -1; self.reward = nil; } return; }
    if ([action isEqual:@"drop_inter"]) { if (self.it == t) { self.it = -1; self.inter = nil; } return; }
    if ([action isEqual:@"confirm_banner"]) {
        if ([self canLoad] && self.bt == t && self.reserved == v && v > 0) self.banner.hidden = NO;
        return;
    }
    if ([action isEqual:@"banner"]) {
        [self dropBanner]; self.bt = t;
        if (![self canLoad] || !view) { [self emit:"banner" token:t value:0]; return; }
        UILayoutGuide *safe = view.view.safeAreaLayoutGuide;
        GADAdSize size = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(CGRectGetWidth(safe.layoutFrame));
        GADBannerView *banner = [[GADBannerView alloc] initWithAdSize:size];
        self.banner = banner; banner.hidden = YES; banner.delegate = self; banner.adUnitID = setting(@"VolleyBanner"); banner.rootViewController = view;
        banner.translatesAutoresizingMaskIntoConstraints = NO; [view.view addSubview:banner];
        [NSLayoutConstraint activateConstraints:@[[banner.centerXAnchor constraintEqualToAnchor:safe.centerXAnchor],[banner.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor]]];
        [banner loadRequest:[self request]]; return;
    }
    if ([action isEqual:@"load_reward"]) {
        self.rt = t; self.reward = nil;
        if (![self canLoad]) { [self emit:"reward_failed" token:t value:-1]; return; }
        [GADRewardedAd loadWithAdUnitID:setting(@"VolleyRewarded") request:[self request] completionHandler:^(GADRewardedAd *ad, NSError *error) {
            if (self.rt != t || self.stopped) return;
            self.reward = ad; ad.fullScreenContentDelegate = self;
            adDiagnostic(ad ? "reward_loaded" : "reward_load_error", ad ? 0 : adError(error));
            [self emit:ad ? "reward_loaded" : "reward_failed" token:t value:ad ? 0 : adError(error)];
        }]; return;
    }
    if ([action isEqual:@"load_inter"]) {
        self.it = t; self.inter = nil;
        if (![self canLoad]) { [self emit:"inter_failed" token:t value:-1]; return; }
        [GADInterstitialAd loadWithAdUnitID:setting(@"VolleyInterstitial") request:[self request] completionHandler:^(GADInterstitialAd *ad, NSError *error) {
            if (self.it != t || self.stopped) return;
            self.inter = ad; ad.fullScreenContentDelegate = self;
            adDiagnostic(ad ? "inter_loaded" : "inter_load_error", ad ? 0 : adError(error));
            [self emit:ad ? "inter_loaded" : "inter_failed" token:t value:ad ? 0 : adError(error)];
        }]; return;
    }
    if ([action isEqual:@"show_reward"]) {
        if (![self canLoad] || t != self.rt || !view || ![self.reward canPresentFromRootViewController:view error:nullptr]) { [self emit:"reward_show_failed" token:t value:-1]; return; }
        [self.reward presentFromRootViewController:view userDidEarnRewardHandler:^{ [self emit:"reward_earned" token:t value:1]; }];
    } else if ([action isEqual:@"show_inter"]) {
        if (![self canLoad] || t != self.it || !view || ![self.inter canPresentFromRootViewController:view error:nullptr]) { [self emit:"inter_failed" token:t value:-1]; return; }
        [self.inter presentFromRootViewController:view];
    }
}
- (void)bannerViewDidReceiveAd:(GADBannerView *)banner {
    if (banner != self.banner) return;
    adDiagnostic("banner_loaded", 0);
    UIView *surface = banner.superview;
    if (!surface || !banner.window) { [self emit:"banner" token:self.bt value:0]; return; }
    [surface layoutIfNeeded];
    // Physical pixels from the rendering view's bottom through the banner top and margin.
    CGFloat depth = CGRectGetMaxY(surface.bounds) - CGRectGetMinY(banner.frame) + 8.0;
    self.reserved = (int32_t)ceil(MAX(0.0, depth) * surface.contentScaleFactor);
    [self emit:"banner" token:self.bt value:self.reserved];
}
- (void)bannerView:(GADBannerView *)banner didFailToReceiveAdWithError:(NSError *)error {
    if (banner == self.banner) { adDiagnostic("banner_load_error",adError(error)); int64_t t = self.bt; [self dropBanner]; [self emit:"banner" token:t value:0]; }
}
- (void)adWillPresentFullScreenContent:(id<GADFullScreenPresentingAd>)ad {
    if (ad == self.reward) [self emit:"reward_shown" token:self.rt value:0];
    if (ad == self.inter) [self emit:"inter_shown" token:self.it value:0];
}
- (void)adDidDismissFullScreenContent:(id<GADFullScreenPresentingAd>)ad {
    if (ad == self.reward) { [self emit:"reward_closed" token:self.rt value:0]; self.reward = nil; }
    if (ad == self.inter) { [self emit:"inter_closed" token:self.it value:0]; self.inter = nil; }
}
- (void)ad:(id<GADFullScreenPresentingAd>)ad didFailToPresentFullScreenContentWithError:(NSError *)error {
    if (ad == self.reward) { [self emit:"reward_show_failed" token:self.rt value:(int32_t)error.code]; self.reward = nil; }
    if (ad == self.inter) { [self emit:"inter_failed" token:self.it value:(int32_t)error.code]; self.inter = nil; }
}
@end
#endif

extern "C" bool vw_ads_supported() {
#if VOLLEY_ADS
    return [setting(@"VolleyAdsEnabled") boolValue];
#else
    return false;
#endif
}

extern "C" void vw_ads_command(const char *name, int64_t token, int32_t value, VWEvent callback) {
#if VOLLEY_ADS
    if (!vw_ads_supported()) return;
    NSString *action = [NSString stringWithUTF8String:name];
    dispatch_async(dispatch_get_main_queue(), ^{
        static VWAds *bridge;
        if (!bridge) bridge = [[VWAds alloc] init];
        bridge.callback = callback; [bridge command:action token:token value:value];
        if ([action isEqual:@"stop"]) bridge = nil;
    });
#endif
}
