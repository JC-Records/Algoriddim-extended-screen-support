//
//  DJExtendedDisplayManager.m
//  djayPro
//
//  Mock extension to demonstrate secondary-screen deck rendering support.
//  Integrates with DJScreenManager and DJDeckRenderer.
//

#import "DJExtendedDisplayManager.h"
#import "DJScreenManager.h"
#import "DJDeckRenderer.h"
#import <AVFoundation/AVFoundation.h>

@interface DJExtendedDisplayManager ()
@property (nonatomic, strong) UIWindow *externalWindow;
@property (nonatomic, strong) UIView *externalRootView;
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic, strong) DJDeckRenderer *deckRenderer;
@end

@implementation DJExtendedDisplayManager

- (instancetype)initWithRenderer:(DJDeckRenderer *)renderer {
    self = [super init];
    if (self) {
        _deckRenderer = renderer;
        [self registerForScreenNotifications];
    }
    return self;
}

#pragma mark - Screen Handling

- (void)registerForScreenNotifications {
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(_screenDidConnect:)
                                                 name:UIScreenDidConnectNotification
                                               object:nil];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(_screenDidDisconnect:)
                                                 name:UIScreenDidDisconnectNotification
                                               object:nil];
}

- (void)_screenDidConnect:(NSNotification *)note {
    UIScreen *external = note.object;
    
    self.externalWindow = [[UIWindow alloc] initWithFrame:external.bounds];
    self.externalWindow.screen = external;

    self.externalRootView = [[UIView alloc] initWithFrame:self.externalWindow.bounds];
    self.externalRootView.backgroundColor = [UIColor blackColor];

    [self.externalWindow addSubview:self.externalRootView];
    self.externalWindow.hidden = NO;

    [self _startRenderLoop];
}

- (void)_screenDidDisconnect:(NSNotification *)note {
    [self _stopRenderLoop];
    self.externalWindow = nil;
    self.externalRootView = nil;
}

#pragma mark - Render Loop

- (void)_startRenderLoop {
    self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(_renderFrame)];
    [self.displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSDefaultRunLoopMode];
}

- (void)_stopRenderLoop {
    [self.displayLink invalidate];
    self.displayLink = nil;
}

- (void)_renderFrame {
    if (!self.deckRenderer || !self.externalRootView) return;

    // Example: render waveforms + deck metadata onto secondary display
    UIImage *frame = [self.deckRenderer renderCompositeFrameWithSize:self.externalRootView.bounds.size
                                                      includeWaveform:YES
                                                      includeMetadata:YES
                                                      includeVU:YES];

    CALayer *layer = self.externalRootView.layer;
    layer.contents = (__bridge id)frame.CGImage;
    layer.contentsGravity = kCAGravityResizeAspect;
}

@end
