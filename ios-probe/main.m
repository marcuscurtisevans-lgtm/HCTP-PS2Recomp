#import <UIKit/UIKit.h>
#import <OpenGLES/EAGL.h>
#import <OpenGLES/ES2/gl.h>
#import "ProbeResult.h"

static UIColor *Color(CGFloat r, CGFloat g, CGFloat b) {
    return [UIColor colorWithRed:r green:g blue:b alpha:1];
}

static UILabel *Label(NSString *text, CGFloat size, UIFontWeight weight, UIColor *color) {
    UILabel *label = [UILabel new];
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

// An original offscreen clear/readback; no game data or graphics are needed.
static BOOL CheckGraphics(NSString **detail) {
    EAGLContext *previous = [EAGLContext currentContext];
    EAGLContext *context = [[EAGLContext alloc] initWithAPI:kEAGLRenderingAPIOpenGLES2];
    if (!context || ![EAGLContext setCurrentContext:context]) {
        *detail = @"Could not create an OpenGL ES 2 context.";
        return NO;
    }

    GLuint framebuffer = 0, renderbuffer = 0;
    glGenFramebuffers(1, &framebuffer);
    glBindFramebuffer(GL_FRAMEBUFFER, framebuffer);
    glGenRenderbuffers(1, &renderbuffer);
    glBindRenderbuffer(GL_RENDERBUFFER, renderbuffer);
    glRenderbufferStorage(GL_RENDERBUFFER, GL_RGBA4, 4, 4);
    glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0,
                              GL_RENDERBUFFER, renderbuffer);
    BOOL complete = glCheckFramebufferStatus(GL_FRAMEBUFFER) == GL_FRAMEBUFFER_COMPLETE;
    GLubyte pixel[4] = {0, 0, 0, 0};
    if (complete) {
        glViewport(0, 0, 4, 4);
        glClearColor(0, 1, 0, 1);
        glClear(GL_COLOR_BUFFER_BIT);
        glReadPixels(1, 1, 1, 1, GL_RGBA, GL_UNSIGNED_BYTE, pixel);
    }
    BOOL pass = complete && glGetError() == GL_NO_ERROR
        && pixel[0] < 16 && pixel[1] > 239 && pixel[2] < 16 && pixel[3] > 239;
    const GLubyte *renderer = glGetString(GL_RENDERER);
    NSString *name = renderer ? [NSString stringWithUTF8String:(const char *)renderer] : nil;
    *detail = pass ? [NSString stringWithFormat:@"GPU: %@", name ?: @"OpenGL ES 2"]
                   : @"OpenGL ES framebuffer or pixel readback failed.";
    glDeleteRenderbuffers(1, &renderbuffer);
    glDeleteFramebuffers(1, &framebuffer);
    [EAGLContext setCurrentContext:previous];
    return pass;
}

@interface ProbeViewController : UIViewController
@property(nonatomic, strong) UILabel *headline;
@property(nonatomic, strong) UILabel *detail;
@property(nonatomic, strong) NSArray<UILabel *> *results;
@property(nonatomic, strong) UIButton *runButton;
@end

@implementation ProbeViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = Color(0.043, 0.071, 0.125);
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;

    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scroll];
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor]
    ]];

    UIStackView *stack = [UIStackView new];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 16;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:24],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:22],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-22],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-44]
    ]];

    UIColor *light = UIColor.whiteColor;
    UIColor *muted = Color(0.65, 0.71, 0.80);
    UIColor *accent = Color(0.32, 0.87, 0.69);

    [stack addArrangedSubview:Label(@"Runtime Lab", 34, UIFontWeightBold, light)];
    NSString *device = [NSString stringWithFormat:@"iPhoneOS %@ · ARM64 · v0.1",
                         UIDevice.currentDevice.systemVersion];
    [stack addArrangedSubview:Label(device, 15, UIFontWeightMedium, accent)];
    self.headline = Label(@"Ready to test", 25, UIFontWeightSemibold, light);
    [stack addArrangedSubview:self.headline];

    NSArray<NSString *> *titles = @[@"Runtime memory allocation",
        @"32-bit read / write", @"Scratchpad isolation", @"128-bit SIMD read / write",
        @"OpenGL ES GPU readback"];
    NSArray<NSString *> *descriptions = @[@"32 MB RAM, IOP, VRAM and scratchpad",
        @"Known word and little-endian byte", @"Independent memory region",
        @"Four-lane vector round-trip", @"Render and read an original test pixel"];

    NSMutableArray<UILabel *> *statusLabels = [NSMutableArray array];
    for (NSUInteger i = 0; i < titles.count; i++) {
        UIStackView *card = [UIStackView new];
        card.axis = UILayoutConstraintAxisVertical;
        card.spacing = 5;
        card.layoutMargins = UIEdgeInsetsMake(13, 14, 13, 14);
        card.layoutMarginsRelativeArrangement = YES;
        card.backgroundColor = Color(0.10, 0.14, 0.22);
        card.layer.cornerRadius = 13;

        [card addArrangedSubview:Label(titles[i], 17, UIFontWeightSemibold, light)];
        [card addArrangedSubview:Label(descriptions[i], 13, UIFontWeightRegular, muted)];
        UILabel *status = Label(@"Not run", 13, UIFontWeightBold, muted);
        [card addArrangedSubview:status];
        [statusLabels addObject:status];
        [stack addArrangedSubview:card];
    }
    self.results = statusLabels;
    self.detail = Label(@"Runs local diagnostic data only. No game files are loaded.",
                        14, UIFontWeightRegular, muted);
    [stack addArrangedSubview:self.detail];

    UIButtonConfiguration *config = [UIButtonConfiguration filledButtonConfiguration];
    config.title = @"Run diagnostics";
    config.baseBackgroundColor = accent;
    config.baseForegroundColor = Color(0.04, 0.16, 0.13);
    config.cornerStyle = UIButtonConfigurationCornerStyleLarge;
    config.contentInsets = NSDirectionalEdgeInsetsMake(16, 16, 16, 16);
    self.runButton = [UIButton buttonWithConfiguration:config primaryAction:nil];
    [self.runButton addTarget:self action:@selector(runTests) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:self.runButton];
}

- (void)runTests {
    self.runButton.enabled = NO;
    self.headline.text = @"Running diagnostics…";
    self.detail.text = @"Testing the linked runtime and GPU.";
    for (UILabel *label in self.results) {
        label.text = @"Running";
        label.textColor = Color(0.65, 0.71, 0.80);
    }

    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool {
            ProbeResult result = RunRuntimeProbe();
            NSString *gpuDetail = nil;
            BOOL gpuPass = CheckGraphics(&gpuDetail);
            NSString *runtimeDetail = result.detail[0]
                ? [NSString stringWithUTF8String:result.detail] : nil;
            dispatch_async(dispatch_get_main_queue(), ^{
                uint32_t flags[] = {ProbeMemoryAllocated, ProbeScalarReadWrite,
                    ProbeScratchpad, ProbeVectorReadWrite};
                NSUInteger passed = 0;
                for (NSUInteger i = 0; i < 4; i++) {
                    BOOL complete = (result.completedMask & flags[i]) != 0;
                    BOOL pass = (result.passedMask & flags[i]) != 0;
                    UILabel *label = self.results[i];
                    label.text = !complete ? @"NOT RUN" : pass ? @"PASS" : @"FAIL";
                    label.textColor = !complete ? Color(0.65, 0.71, 0.80)
                        : pass ? Color(0.32, 0.87, 0.69) : Color(1, 0.40, 0.39);
                    passed += pass ? 1 : 0;
                }
                self.results[4].text = gpuPass ? @"PASS" : @"FAIL";
                self.results[4].textColor = gpuPass ? Color(0.32, 0.87, 0.69) : Color(1, 0.40, 0.39);
                passed += gpuPass ? 1 : 0;
                self.headline.text = [NSString stringWithFormat:@"%lu / 5 passed", (unsigned long)passed];
                self.detail.text = [NSString stringWithFormat:@"Runtime tests: %.1f ms\n%@%@%@\nGame execution has not been tested.",
                                    result.elapsedMs, gpuDetail ?: @"GPU result unavailable",
                                    runtimeDetail ? @"\nRuntime: " : @"", runtimeDetail ?: @""];
                self.runButton.enabled = YES;
                UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, self.headline.text);
            });
        }
    });
}
@end

@interface ProbeSceneDelegate : UIResponder <UIWindowSceneDelegate>
@property(nonatomic, strong) UIWindow *window;
@end

@implementation ProbeSceneDelegate
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session
      options:(UISceneConnectionOptions *)connectionOptions {
    if (![scene isKindOfClass:[UIWindowScene class]]) return;
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.rootViewController = [ProbeViewController new];
    [self.window makeKeyAndVisible];
}
@end

@interface ProbeAppDelegate : UIResponder <UIApplicationDelegate>
@end
@implementation ProbeAppDelegate
- (UISceneConfiguration *)application:(UIApplication *)application
        configurationForConnectingSceneSession:(UISceneSession *)session
        options:(UISceneConnectionOptions *)options {
    UISceneConfiguration *config = [[UISceneConfiguration alloc] initWithName:@"Default"
                                                                  sessionRole:session.role];
    config.delegateClass = [ProbeSceneDelegate class];
    return config;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([ProbeAppDelegate class]));
    }
}
