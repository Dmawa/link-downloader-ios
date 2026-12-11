// Theme.m —— 颜色令牌 + 通用组件实现
#import "Theme.h"

UIColor *LDColor(uint32_t light, uint32_t dark) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) {
        uint32_t v = t.userInterfaceStyle == UIUserInterfaceStyleDark ? dark : light;
        return [UIColor colorWithRed:((v >> 16) & 0xFF) / 255.0
                               green:((v >> 8) & 0xFF) / 255.0
                                blue:(v & 0xFF) / 255.0
                               alpha:1];
    }];
}

UIColor *LDBg        = nil;
UIColor *LDSidebar   = nil;
UIColor *LDSurface   = nil;
UIColor *LDText      = nil;
UIColor *LDText3     = nil;
UIColor *LDBrand     = nil;
UIColor *LDAccent    = nil;
UIColor *LDPrimary   = nil;
UIColor *LDPrimaryFg = nil;
UIColor *LDOk        = nil;
UIColor *LDErr       = nil;
UIColor *LDInfo      = nil;
UIColor *LDWarn      = nil;
UIColor *LDWarnBg    = nil;
UIColor *LDSeparator = nil;
UIColor *LDThumbBg   = nil;
UIColor *LDChipBg    = nil;

__attribute__((constructor)) static void LDInitColors(void) {
    LDBg        = LDColor(0xFAF9F5, 0x262624);   // 主背景（象牙白/暖深灰，非纯黑）
    LDSidebar   = LDColor(0xF3F1EA, 0x1F1E1D);   // 抽屉
    LDSurface   = LDColor(0xFFFFFF, 0x30302E);   // 卡片、输入框
    LDText      = LDColor(0x141413, 0xFAF9F5);
    LDText3     = LDColor(0x73726C, 0xA6A39A);
    LDBrand     = LDColor(0xD97757, 0xD97757);   // 星芒、进度条
    LDAccent    = LDColor(0xC96442, 0xC96442);   // 发送、开关
    LDPrimary   = LDColor(0x141413, 0xFAF9F5);   // 主按钮（浅黑深白）
    LDPrimaryFg = LDColor(0xFAF9F5, 0x141413);
    LDOk        = LDColor(0x55733A, 0x8FAF6A);
    LDErr       = LDColor(0xB3452F, 0xE07B5F);
    LDInfo      = LDColor(0x3C6A9C, 0x7AA5CF);
    LDWarn      = LDColor(0x8A6D1A, 0xD9B95C);
    LDWarnBg    = LDColor(0xF7F0D8, 0x3A3423);
    LDSeparator = [LDColor(0x141413, 0xFAF9F5) colorWithAlphaComponent:0.09];
    LDThumbBg   = LDColor(0xECE9E0, 0x3A3A37);
    LDChipBg    = [LDColor(0x141413, 0xFAF9F5) colorWithAlphaComponent:0.05];
}

#pragma mark - LDSparkView（8 根圆头棒，CADisplayLink 伸缩）

@interface LDSparkView ()
@property (nonatomic, strong) CADisplayLink *link;
@property (nonatomic, strong) NSMutableArray<CAShapeLayer *> *rays;
@property (nonatomic, assign) CFTimeInterval start;
@end

@implementation LDSparkView

- (instancetype)initWithSize:(CGFloat)size {
    if (self = [super initWithFrame:CGRectMake(0, 0, size, size)]) {
        self.rays = [NSMutableArray new];
        CGFloat c = size / 2, inner = size * 0.15, outer = size * 0.33;
        for (int i = 0; i < 8; i++) {
            CAShapeLayer *l = CAShapeLayer.new;
            l.strokeColor = LDBrand.CGColor;
            l.lineWidth = size * 0.085;
            l.lineCap = kCALineCapRound;
            CGFloat a = i * M_PI_4;
            l.transform = CATransform3DMakeRotation(a, 0, 0, 1);
            [self.layer addSublayer:l];
            [self.rays addObject:l];
            [self updateRay:l center:c inner:inner outer:outer phase:i * 0.7];
        }
    }
    return self;
}

- (void)updateRay:(CAShapeLayer *)l center:(CGFloat)c inner:(CGFloat)i outer:(CGFloat)o phase:(double)p {
    CGFloat shrink = 1;
    if (self.thinking) {
        double t = CACurrentMediaTime() - self.start;
        shrink = 0.55 + 0.45 * (0.5 + 0.5 * sin(t * 5 + p * 2));
    }
    UIBezierPath *path = [UIBezierPath new];
    [path moveToPoint:CGPointMake(c, c - i)];
    [path addLineToPoint:CGPointMake(c, c - i - (o - i) * shrink)];
    l.path = path.CGPath;
}

- (void)setThinking:(BOOL)thinking {
    _thinking = thinking;
    self.start = CACurrentMediaTime();
    if (thinking && !self.link) {
        self.link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick)];
        [self.link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    }
}

- (void)tick {
    CGFloat c = self.bounds.size.width / 2, inner = self.bounds.size.width * 0.15, outer = self.bounds.size.width * 0.33;
    for (int i = 0; i < 8; i++) [self updateRay:self.rays[i] center:c inner:inner outer:outer phase:i * 0.7];
}

- (void)dealloc { [self.link invalidate]; }

@end

#pragma mark - LDIconButton（44×44 热区）

@implementation LDIconButton

- (instancetype)initWithSymbol:(NSString *)sfSymbol
                    accessibility:(NSString *)label
                           action:(void (^)(void))action {
    if (self = [super initWithFrame:CGRectMake(0, 0, LDMinTouch, LDMinTouch)]) {
        [self setImage:[UIImage systemImageNamed:sfSymbol] forState:UIControlStateNormal];
        self.tintColor = LDText;
        self.imageView.contentMode = UIViewContentModeScaleAspectFit;
        self.accessibilityLabel = label;
        [self addTarget:self action:@selector(tap) forControlEvents:UIControlEventTouchUpInside];
        self.tapAction = action;
    }
    return self;
}

- (void)tap { if (self.tapAction) self.tapAction(); }

- (void)setBadge:(NSInteger)badge {
    if (badge <= 0) return;
    UILabel *b = UILabel.new;
    b.text = badge > 99 ? @"99+" : [NSString stringWithFormat:@"%ld", (long)badge];
    b.font = [UIFont systemFontOfSize:10 weight:UIFontWeightBold];
    b.textColor = UIColor.whiteColor;
    b.backgroundColor = LDBrand;
    b.textAlignment = NSTextAlignmentCenter;
    b.layer.cornerRadius = 9;
    b.layer.masksToBounds = YES;
    b.layer.borderWidth = 1.5;
    b.layer.borderColor = LDBg.CGColor;
    b.frame = CGRectMake(LDMinTouch - 22, 6, 18, 18);
    b.accessibilityLabel = [NSString stringWithFormat:@"%@ %ld 条", self.accessibilityLabel, (long)badge];
    [self addSubview:b];
}

@end

#pragma mark - LDChip

@interface LDChip ()
@property (nonatomic, strong) UILabel *label;
@end

@implementation LDChip

- (instancetype)initWithTitle:(NSString *)title {
    if (self = [super initWithFrame:CGRectMake(0, 0, 10, 32)]) {
        self.label = [UILabel new];
        self.label.text = title;
        self.label.font = [UIFont systemFontOfSize:12.5];
        [self addSubview:self.label];
        self.layer.cornerRadius = 16;
        self.layer.masksToBounds = YES;
        self.on = NO;
        [self addTarget:self action:@selector(toggle) forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}

- (void)toggle { self.on = !self.on; if (self.onAction) self.onAction(); }

- (void)setOn:(BOOL)on {
    _on = on;
    self.backgroundColor = on ? [LDAccent colorWithAlphaComponent:0.16] : LDChipBg;
    self.label.textColor = on ? LDAccent : LDText3;
    self.label.font = [UIFont systemFontOfSize:12.5 weight:on ? UIFontWeightSemibold : UIFontWeightRegular];
    [self updateSize];
}

- (void)updateSize {
    [self.label sizeToFit];
    self.frame = CGRectMake(self.frame.origin.x, self.frame.origin.y,
                            self.label.frame.size.width + 22, 32);
    self.label.frame = CGRectMake(11, 7.5, self.label.frame.size.width, 17);
}

@end

#pragma mark - LDPrimaryButton

@implementation LDPrimaryButton

- (instancetype)initWithTitle:(NSString *)title action:(void (^)(void))action {
    if (self = [super initWithFrame:CGRectMake(0, 0, 88, 38)]) {
        self.minHeight = 38;
        [self setTitle:title forState:UIControlStateNormal];
        self.titleLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
        self.backgroundColor = LDPrimary;
        self.tintColor = LDPrimaryFg;
        self.layer.cornerRadius = LDButtonRadius;
        self.layer.masksToBounds = YES;
        self.tapAction = action;
        [self addTarget:self action:@selector(tap) forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}

- (void)tap { if (self.tapAction) self.tapAction(); }

- (void)setDisabled:(BOOL)disabled {
    self.enabled = !disabled;
    self.alpha = disabled ? 0.4 : 1;
}

@end

#pragma mark - LDCardView

@implementation LDCardView

- (instancetype)initWithFrame:(CGRect)frame {
    if (self = [super initWithFrame:frame]) {
        self.backgroundColor = LDSurface;
        self.layer.cornerRadius = LDCardRadius;
        self.layer.borderWidth = 1;
        self.layer.borderColor = LDSeparator.CGColor;
        self.layer.masksToBounds = YES;
        _content = UIView.new;
        _content.backgroundColor = UIColor.clearColor;
        [self addSubview:_content];
    }
    return self;
}

@end

#pragma mark - LDProgressLine

@interface LDProgressLine ()
@property (nonatomic, strong) UIView *track, *bar;
@end

@implementation LDProgressLine

- (instancetype)init {
    if (self = [super initWithFrame:CGRectMake(0, 0, 10, 4)]) {
        self.track = UIView.new;
        self.track.backgroundColor = LDChipBg;
        self.track.layer.cornerRadius = 2;
        self.bar = UIView.new;
        self.bar.backgroundColor = LDBrand;
        self.bar.layer.cornerRadius = 2;
        [self addSubview:self.track];
        [self addSubview:self.bar];
    }
    return self;
}

- (void)layoutSubviews {
    super.layoutSubviews;
    self.track.frame = self.bounds;
    NSNumber *p = self.progress;
    CGFloat w = p ? self.bounds.size.width * MIN(p.doubleValue, 1) : 40;
    self.bar.frame = CGRectMake(0, 0, w, 4);
}

- (void)setProgress:(NSNumber *)progress {
    _progress = progress;
    [UIView animateWithDuration:0.25 animations:[self layoutSubviews]];
}

@end

#pragma mark - LDAvatarView

@implementation LDAvatarView

- (instancetype)initWithName:(NSString *)name size:(CGFloat)size {
    if (self = [super initWithFrame:CGRectMake(0, 0, size, size)]) {
        self.backgroundColor = LDAccent;
        self.layer.cornerRadius = size / 2;
        self.layer.masksToBounds = YES;
        UILabel *l = UILabel.new;
        l.text = [name length] ? [name substringToIndex:1] : @"M";
        l.font = [UIFont systemFontOfSize:size * 0.42 weight:UIFontWeightBold];
        l.textColor = UIColor.whiteColor;
        l.textAlignment = NSTextAlignmentCenter;
        l.frame = self.bounds;
        l.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self addSubview:l];
        self.accessibilityLabel = [NSString stringWithFormat:@"头像：%@", name];
    }
    return self;
}

@end

#pragma mark - LDToast

static UIView *toastHost = nil;

@implementation LDToast

+ (void)setHostView:(UIView *)view { toastHost = view; }

+ (void)show:(NSString *)message {
    if (!toastHost) return;
    UILabel *l = UILabel.new;
    l.text = message;
    l.font = [UIFont systemFontOfSize:13];
    l.textColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) {
        return t.userInterfaceStyle == UIUserInterfaceStyleDark ? UIColor.blackColor : UIColor.whiteColor;
    }];
    l.textAlignment = NSTextAlignmentCenter;
    l.numberOfLines = 1;
    UIView *pill = UIView.new;
    pill.backgroundColor = [[UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) {
        return t.userInterfaceStyle == UIUserInterfaceStyleDark ? UIColor.whiteColor : UIColor.blackColor;
    }] colorWithAlphaComponent:0.92];
    pill.layer.cornerRadius = 20;
    pill.layer.masksToBounds = YES;
    [pill addSubview:l];
    [toastHost addSubview:pill];
    CGSize ts = [l sizeThatFits:CGSizeMake(300, 20)];
    l.frame = CGRectMake(20, 11, MIN(ts.width, 260), 17);
    pill.frame = CGRectMake((toastHost.bounds.size.width - (l.frame.size.width + 40)) / 2,
                            toastHost.bounds.size.height - 130, l.frame.size.width + 40, 39);
    pill.alpha = 0;
    pill.transform = CGAffineTransformMakeTranslation(0, 10);
    [UIView animateWithDuration:0.3 animations:^{
        pill.alpha = 1; pill.transform = CGAffineTransformIdentity;
    }];
    [UIView animateWithDuration:0.3 delay:2.0 options:0 animations:^{
        pill.alpha = 0; pill.transform = CGAffineTransformMakeTranslation(0, 8);
    } completion:^(__unused BOOL done) { [pill removeFromSuperview]; }];
    UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [g impactOccurred];
}

@end
