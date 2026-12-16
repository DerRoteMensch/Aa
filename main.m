#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>

static NSString *const kHome = @"https://nyaweb.com";
// Render cap: lowers GPU load on 3x phones. Set to 3 for full sharpness.
static const int kMaxDPR = 2;

static BOOL Ours(NSURL *u) {
  NSString *h = u.host.lowercaseString;
  return [h isEqualToString:@"nyaweb.com"] || [h hasSuffix:@".nyaweb.com"];
}

static BOOL IsWeb(NSURL *u) {
  NSString *s = u.scheme.lowercaseString;
  return [s isEqualToString:@"http"] || [s isEqualToString:@"https"];
}

static BOOL IsInternal(NSURL *u) {
  NSString *s = u.scheme.lowercaseString;
  return [s isEqualToString:@"about"] || [s isEqualToString:@"blob"] || [s isEqualToString:@"data"];
}

@interface VC : UIViewController <WKNavigationDelegate, WKUIDelegate>
@property (nonatomic, strong) WKWebView *web;
@property (nonatomic, strong) WKWebView *popup;
@property (nonatomic, strong) UIButton *closeBtn;
@end

@implementation VC

- (void)tune:(WKWebView *)w {
  w.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  w.navigationDelegate = self;
  w.UIDelegate = self;
  w.opaque = YES;
  w.backgroundColor = UIColor.blackColor;
  w.allowsLinkPreview = NO;
  UIScrollView *s = w.scrollView;
  s.backgroundColor = UIColor.blackColor;
  s.bounces = NO;
  s.showsVerticalScrollIndicator = NO;
  s.showsHorizontalScrollIndicator = NO;
  s.minimumZoomScale = 1.0;
  s.maximumZoomScale = 1.0;
  s.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
}

- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = UIColor.blackColor;

  WKWebViewConfiguration *cfg = [WKWebViewConfiguration new];
  cfg.allowsInlineMediaPlayback = YES;
  cfg.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeNone;
  cfg.allowsAirPlayForMediaPlayback = NO;
  cfg.allowsPictureInPictureMediaPlayback = NO;
  cfg.dataDetectorTypes = WKDataDetectorTypeNone;
  // Required so the site's window.open() works without a fresh tap.
  cfg.preferences.javaScriptCanOpenWindowsAutomatically = YES;

  NSString *js = [NSString stringWithFormat:
    @"if(window.devicePixelRatio>%d){Object.defineProperty(window,'devicePixelRatio',{configurable:true,get:function(){return %d}})}",
    kMaxDPR, kMaxDPR];
  [cfg.userContentController addUserScript:
    [[WKUserScript alloc] initWithSource:js
                           injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                        forMainFrameOnly:NO]];

  self.web = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:cfg];
  [self tune:self.web];
  [self.view addSubview:self.web];

  self.closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
  [self.closeBtn setTitle:@"\u2715" forState:UIControlStateNormal];
  [self.closeBtn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
  self.closeBtn.backgroundColor = [UIColor colorWithWhite:0 alpha:0.55];
  self.closeBtn.layer.cornerRadius = 16;
  self.closeBtn.hidden = YES;
  [self.closeBtn addTarget:self action:@selector(removePopup) forControlEvents:UIControlEventTouchUpInside];
  [self.view addSubview:self.closeBtn];

  [self.web loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:kHome]]];
}

- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  UIEdgeInsets in = self.view.safeAreaInsets;
  self.closeBtn.frame = CGRectMake(self.view.bounds.size.width - 44 - in.right,
                                   MAX(in.top, 8) + 4, 32, 32);
}

- (void)removePopup {
  if (!self.popup) return;
  [self.popup stopLoading];
  self.popup.navigationDelegate = nil;
  self.popup.UIDelegate = nil;
  [self.popup removeFromSuperview];
  self.popup = nil;
  self.closeBtn.hidden = YES;
}

#pragma mark - Status / gestures

- (BOOL)prefersStatusBarHidden { return YES; }
- (BOOL)prefersHomeIndicatorAutoHidden { return YES; }
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures { return UIRectEdgeBottom; }

#pragma mark - WKUIDelegate

// Gives window.open() / target=_blank a real window that stays linked to the site.
- (WKWebView *)webView:(WKWebView *)w
    createWebViewWithConfiguration:(WKWebViewConfiguration *)c
               forNavigationAction:(WKNavigationAction *)a
                    windowFeatures:(WKWindowFeatures *)f {
  [self removePopup];
  WKWebView *p = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:c];
  [self tune:p];
  [self.view addSubview:p];
  [self.view bringSubviewToFront:self.closeBtn];
  self.closeBtn.hidden = NO;
  self.popup = p;
  return p;
}

- (void)webViewDidClose:(WKWebView *)w {
  if (w == self.popup) [self removePopup];
}

- (void)webView:(WKWebView *)w runJavaScriptAlertPanelWithMessage:(NSString *)m
    initiatedByFrame:(WKFrameInfo *)f completionHandler:(void (^)(void))done {
  UIAlertController *ac = [UIAlertController alertControllerWithTitle:nil message:m
                                                       preferredStyle:UIAlertControllerStyleAlert];
  [ac addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault
                                       handler:^(UIAlertAction *x) { done(); }]];
  [self presentViewController:ac animated:YES completion:nil];
}

- (void)webView:(WKWebView *)w runJavaScriptConfirmPanelWithMessage:(NSString *)m
    initiatedByFrame:(WKFrameInfo *)f completionHandler:(void (^)(BOOL))done {
  UIAlertController *ac = [UIAlertController alertControllerWithTitle:nil message:m
                                                       preferredStyle:UIAlertControllerStyleAlert];
  [ac addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel
                                       handler:^(UIAlertAction *x) { done(NO); }]];
  [ac addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault
                                       handler:^(UIAlertAction *x) { done(YES); }]];
  [self presentViewController:ac animated:YES completion:nil];
}

#pragma mark - WKNavigationDelegate

- (void)webViewWebContentProcessDidTerminate:(WKWebView *)w {
  if (w == self.popup) [self removePopup];
  else [w reload];
}

- (void)webView:(WKWebView *)w decidePolicyForNavigationAction:(WKNavigationAction *)a
    decisionHandler:(void (^)(WKNavigationActionPolicy))done {
  NSURL *u = a.request.URL;
  if (!u) { done(WKNavigationActionPolicyCancel); return; }

  // Iframes and internal schemes always load in place.
  if ((a.targetFrame && !a.targetFrame.isMainFrame) || IsInternal(u)) {
    done(WKNavigationActionPolicyAllow); return;
  }

  // The game tab may load any web page inside the app.
  if (w == self.popup && IsWeb(u)) {
    done(WKNavigationActionPolicyAllow); return;
  }

  if (Ours(u)) { done(WKNavigationActionPolicyAllow); return; }

  // Everything else (other sites, app schemes) goes to the system.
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
  self.window.backgroundColor = UIColor.blackColor;
  self.window.rootViewController = [VC new];
  [self.window makeKeyAndVisible];
  app.idleTimerDisabled = YES;
  return YES;
}

@end

int main(int argc, char *argv[]) {
  @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(AppDelegate.class)); }
}
