#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>

static BOOL Ours(NSURL *u) {
    NSString *h = u.host.lowercaseString;
    return [h isEqualToString:@"nyaweb.com"] || [h hasSuffix:@".nyaweb.com"];
}

@interface VC : UIViewController <WKNavigationDelegate>
@property WKWebView *web;
@end
@implementation VC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.blackColor;
    WKWebViewConfiguration *cfg = [WKWebViewConfiguration new];
    cfg.allowsInlineMediaPlayback = YES;
    cfg.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeNone;
    // Render limit: change both 2s to 3 for full sharpness
    NSString *js = @"if(window.devicePixelRatio>2){Object.defineProperty(window,'devicePixelRatio',{configurable:true,get:function(){return 2}})}";
    [cfg.userContentController addUserScript:[[WKUserScript alloc] initWithSource:js
        injectionTime:WKUserScriptInjectionTimeAtDocumentStart forMainFrameOnly:NO]];
    self.web = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:cfg];
    self.web.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.web.navigationDelegate = self;
    self.web.scrollView.bounces = NO;
    [self.view addSubview:self.web];
    [self.web loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"https://nyaweb.com"]]];
}
- (BOOL)prefersStatusBarHidden { return YES; }
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)w { [w reload]; }
- (void)webView:(WKWebView *)w decidePolicyForNavigationAction:(WKNavigationAction *)a
        decisionHandler:(void (^)(WKNavigationActionPolicy))done {
    NSURL *u = a.request.URL;
    if (a.targetFrame && !a.targetFrame.isMainFrame) { done(WKNavigationActionPolicyAllow); return; }
    if (Ours(u)) {
        if (!a.targetFrame) { [w loadRequest:a.request]; done(WKNavigationActionPolicyCancel); return; }
        done(WKNavigationActionPolicyAllow); return;
    }
    [UIApplication.sharedApplication openURL:u options:@{} completionHandler:nil];
    done(WKNavigationActionPolicyCancel);
}
@end

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end
@implementation AppDelegate
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)o {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [VC new];
    [self.window makeKeyAndVisible];
    app.idleTimerDisabled = YES;
    return YES;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(AppDelegate.class)); }
}
