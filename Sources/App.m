// App.m —— 首页 + Composer + 抽屉 + 视频卡片 / 网盘卡片
#import "App.h"
#import <objc/runtime.h>

#pragma mark - LDHomeViewController

@implementation LDHomeViewController {
    BOOL _parsing;
    CGFloat _kbH;   // 键盘高度（composer 随之抬升）
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = LDBg;

    // 顶部栏（SwiftUI safeArea 自动处理；UIKit 在 viewDidLayoutSubviews 里避开）
    self.drawerBtn = [[LDIconButton alloc] initWithSymbol:@"line.3.horizontal" accessibility:@"打开菜单"
                                                   action:^{ [self openDrawer]; }];
    [self.view addSubview:self.drawerBtn];

    self.titleLabel = UILabel.new;
    self.titleLabel.text = @"解析结果";
    self.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.titleLabel];

    self.countLabel = UILabel.new;
    self.countLabel.font = [UIFont systemFontOfSize:14];
    self.countLabel.textColor = LDText3;
    [self.view addSubview:self.countLabel];

    self.dlBtn = [[LDIconButton alloc] initWithSymbol:@"arrow.down.to.line" accessibility:@"下载"
                                              action:^{ [self push:LDDownloadsViewController.new]; }];
    self.dlBtn.tintColor = LDText;
    [self.dlBtn setBadge:LDStore.shared.downloadBadge];
    [self.view addSubview:self.dlBtn];

    // 空状态：星芒 + 衬线问候
    self.emptyView = UIView.new;
    self.emptyView.backgroundColor = UIColor.clearColor;
    self.heroSpark = [[LDSparkView alloc] initWithSize:30];
    [self.emptyView addSubview:self.heroSpark];
    self.greetingLabel = UILabel.new;
    self.greetingLabel.text = [LDStore greeting];
    self.greetingLabel.font = [UIFont systemFontOfSize:30 weight:UIFontWeightSemibold];
    // 英文衬线 + 中文回退黑体（系统字体族自动回退）
    self.greetingLabel.font = [UIFont fontWithName:@"SourceSerif4-Semibold" size:30]
        ?: [UIFont systemFontOfSize:30 weight:UIFontWeightSemibold];
    self.greetingLabel.textColor = LDText;
    self.greetingLabel.textAlignment = NSTextAlignmentCenter;
    [self.emptyView addSubview:self.greetingLabel];
    UILabel *tip = UILabel.new;
    tip.text = @"粘贴视频、图文、网盘或磁力链接开始解析\n支持一次粘贴多条，自动分开处理";
    tip.font = [UIFont systemFontOfSize:13];
    tip.textColor = LDText3;
    tip.textAlignment = NSTextAlignmentCenter;
    tip.numberOfLines = 0;
    tip.tag = 7;
    [self.emptyView addSubview:tip];
    [self.view addSubview:self.emptyView];

    // 结果列表
    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.backgroundColor = UIColor.clearColor;
    self.table.contentInset = UIEdgeInsetsMake(8, 0, 8, 0);
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    [self.table registerClass:LDVideoCardCell.class forCellReuseIdentifier:@"video"];
    [self.table registerClass:LDPanCardCell.class forCellReuseIdentifier:@"pan"];
    self.table.hidden = YES;
    [self.view addSubview:self.table];

    // 底部 Composer
    [self buildComposer];

    // 抽屉
    self.drawer = [[LDDrawerView alloc] initWithOwner:self];
    [self.view addSubview:self.drawer];

    LDStore.shared.onChange = ^{ [self reloadData]; };
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(keyboardChange:)
                                                 name:UIKeyboardWillChangeFrameNotification
                                               object:nil];
    [self reloadData];
}

- (void)keyboardChange:(NSNotification *)n {
    CGRect end = [n.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    _kbH = end.origin.y >= self.view.bounds.size.height ? 0 : self.view.bounds.size.height - end.origin.y;
    [UIView animateWithDuration:0.25 animations:^{ [self viewDidLayoutSubviews]; }];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillChangeFrameNotification object:nil];
}

- (void)buildComposer {
    self.composer = UIView.new;
    self.composer.backgroundColor = LDBg;
    [self.view addSubview:self.composer];

    UIView *box = UIView.new;
    box.backgroundColor = LDSurface;
    box.layer.cornerRadius = 20;
    box.layer.borderWidth = 1;
    box.layer.borderColor = LDSeparator.CGColor;
    box.layer.shadowColor = UIColor.blackColor.CGColor;
    box.layer.shadowOpacity = 0.10;
    box.layer.shadowRadius = 14;
    box.layer.shadowOffset = CGSizeMake(0, 4);
    box.tag = 1;
    [self.composer addSubview:box];

    self.inputField = UITextField.new;
    self.inputField.placeholder = @"粘贴视频或网盘分享链接…";
    self.inputField.font = [UIFont systemFontOfSize:15];
    self.inputField.textColor = LDText;
    self.inputField.autocorrectionType = UITextAutocorrectionTypeNo;
    self.inputField.delegate = self;
    self.inputField.returnKeyType = UIReturnKeySend;
    self.inputField.tag = 2;
    self.inputField.accessibilityLabel = @"链接输入框";
    [box addSubview:self.inputField];

    UIButton *plus = [[LDMiniButton alloc] initWithSymbol:@"plus" action:^{ [self showCapsSheet]; }];
    plus.tag = 3;
    [box addSubview:plus];

    self.capsChip = [[LDChip alloc] initWithTitle:@"仅视频"];
    self.capsChip.tag = 4;
    self.capsChip.onAction = ^{ [self showCapsSheet]; };
    [box addSubview:self.capsChip];

    self.sendButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.sendButton.frame = CGRectMake(0, 0, 36, 36);
    self.sendButton.layer.cornerRadius = 12;
    self.sendButton.layer.masksToBounds = YES;
    self.sendButton.backgroundColor = LDPrimary;
    self.sendButton.tintColor = LDPrimaryFg;
    self.sendButton.imageEdgeInsets = UIEdgeInsetsMake(6, 6, 6, 6);
    [self.sendButton setImage:[UIImage systemImageNamed:@"doc.on.clipboard"] forState:UIControlStateNormal];
    self.sendButton.accessibilityLabel = @"粘贴并解析";
    [self.sendButton addTarget:self action:@selector(sendTapped) forControlEvents:UIControlEventTouchUpInside];
    self.sendButton.tag = 5;
    [box addSubview:self.sendButton];

    UILabel *saveLabel = UILabel.new;
    saveLabel.text = @"我的下载文件夹";
    saveLabel.font = [UIFont systemFontOfSize:11];
    saveLabel.textColor = LDText3;
    saveLabel.tag = 6;
    [self.composer addSubview:saveLabel];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat top = self.view.safeAreaInsets.top;
    CGFloat bottom = self.view.safeAreaInsets.bottom;

    // 顶部栏
    self.drawerBtn.frame = CGRectMake(8, top, 44, 44);
    self.dlBtn.frame = CGRectMake(w - 52, top, 44, 44);
    self.titleLabel.frame = CGRectMake(60, top, w - 120, 44);
    self.countLabel.frame = CGRectMake(w / 2 + 30, top, 80, 44);

    // Composer 底部固定；键盘弹出时整体抬升到键盘上方
    CGFloat composerH = 118 + bottom + (_kbH > 0 ? _kbH : 0);
    self.composer.frame = CGRectMake(0, self.view.bounds.size.height - composerH, w, composerH);
    UIView *box = [self.composer viewWithTag:1];
    box.frame = CGRectMake(16, 8, w - 32, 76);
    self.inputField.frame = CGRectMake(16, 10, w - 64, 30);
    [self.composer viewWithTag:3].frame = CGRectMake(12, 44, 36, 28);
    self.capsChip.frame = CGRectMake(54, 42, self.capsChip.frame.size.width, 32);
    self.sendButton.frame = CGRectMake(box.frame.size.width - 48, 40, 36, 36);
    [self.composer viewWithTag:6].frame = CGRectMake(24, 88, 150, 14);

    // 列表 / 空状态
    CGFloat listTop = top + 44;
    CGFloat listBottom = self.view.bounds.size.height - composerH - 4;
    self.table.frame = CGRectMake(0, listTop, w, listBottom - listTop);
    self.emptyView.frame = CGRectMake(0, listTop, w, listBottom - listTop);
    CGFloat cy = self.emptyView.bounds.size.height / 2 - 30;
    self.heroSpark.center = CGPointMake(w / 2 - [self.greetingLabel intrinsicContentSize].width / 2 - 16, cy);
    CGSize gs = [self.greetingLabel sizeThatFits:CGSizeMake(w - 40, 40)];
    self.greetingLabel.frame = CGRectMake((w - gs.width) / 2, cy - 17, gs.width, 34);
    UILabel *tip = [self.emptyView viewWithTag:7];
    tip.frame = CGRectMake(24, cy + 30, w - 48, 44);
}

- (void)reloadData {
    NSArray *results = LDStore.shared.results;
    BOOL empty = results.count == 0;
    self.table.hidden = empty;
    self.emptyView.hidden = !empty;
    self.titleLabel.hidden = empty;
    self.countLabel.hidden = empty;
    self.countLabel.text = results.count ? [NSString stringWithFormat:@"· %lu 个", (unsigned long)results.count] : @"";
    UILabel *tip = [self.emptyView viewWithTag:7];
    if (_parsing) {
        self.heroSpark.thinking = YES;
        self.greetingLabel.text = @"";
        tip.text = @"正在解析…";
    } else {
        self.heroSpark.thinking = NO;
        self.greetingLabel.text = [LDStore greeting];
        tip.text = @"粘贴视频、图文、网盘或磁力链接开始解析\n支持一次粘贴多条，自动分开处理";
    }
    [self.table reloadData];
    [self.view setNeedsLayout];
}

#pragma mark Composer 动作

- (void)sendTapped {
    NSString *text = self.inputField.text;
    if (text.length) { [self submit]; return; }
    // 空输入 = 粘贴并解析（用户主动触发）
    NSString *clip = [UIPasteboard generalPasteboard].string;
    if (clip.length) { self.inputField.text = clip; [self submit]; }
    else [LDToast show:@"剪贴板是空的"];
}

- (void)submit {
    NSString *text = [self.inputField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!text.length || _parsing) return;
    _parsing = YES;
    self.inputField.text = nil;
    [self toggleSend:NO];
    UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [g impactOccurred];
    [self reloadData];
    [LDStore.shared submit:text completion:^(__unused NSInteger n) {
        self->_parsing = NO;
        self.greetingLabel.text = [LDStore greeting];
        [LDToast show:@"解析完成"];
        UINotificationFeedbackGenerator *gg = [[UINotificationFeedbackGenerator alloc] init];
        [gg notificationOccurred:UINotificationFeedbackTypeSuccess];
        [self reloadData];
    }];
}

- (void)toggleSend:(BOOL)hasText {
    UIImage *img = [UIImage systemImageNamed:hasText ? @"arrow.up" : @"doc.on.clipboard"];
    [self.sendButton setImage:img forState:UIControlStateNormal];
    self.sendButton.backgroundColor = hasText ? LDAccent : LDPrimary;
    self.sendButton.tintColor = hasText ? UIColor.whiteColor : LDPrimaryFg;
    self.sendButton.accessibilityLabel = hasText ? @"解析" : @"粘贴并解析";
}

- (BOOL)textField:(UITextField *)f shouldChangeCharactersInRange:(NSRange)r replacementString:(NSString *)s {
    NSString *next = [f.text stringByReplacingCharactersInRange:r withString:s];
    [self toggleSend:next.length > 0];
    return YES;
}

- (BOOL)textFieldShouldReturn:(__unused UITextField *)f { [self submit]; return YES; }

- (void)showCapsSheet {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"下载选项" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    void (^cap)(NSString *, void(^)(UIAlertAction *)) = ^(NSString *title, void(^toggle)(UIAlertAction *a)) {
        UIAlertAction *a = [UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:toggle];
        [sheet addAction:a];
    };
    BOOL caps = [self.capsChip.label.text containsString:@"字幕"];
    cap(caps ? @"关闭 字幕 · 弹幕版" : @"打开 字幕 · 弹幕版", ^(UIAlertAction *a) {
        self.capsChip.on = !caps;
        self.capsChip.label.text = caps ? @"字幕 · 弹幕版" : @"仅视频";
        [self.capsChip updateSize];
        return YES;
    });
    [sheet addAction:[UIAlertAction actionWithTitle:@"网站登录信息" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
        [LDToast show:@"网站登录信息（演示）"];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"完成" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

#pragma mark 列表

- (NSInteger)tableView:(__unused UITableView *)tv numberOfRowsInSection:(__unused NSInteger)s {
    return LDStore.shared.results.count;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    id r = LDStore.shared.results[ip.row];
    if ([r isKindOfClass:LDVideoResult.class]) {
        LDVideoCardCell *c = [tv dequeueReusableCellWithIdentifier:@"video" forIndexPath:ip];
        c.result = r; c.owner = self;
        return c;
    }
    LDPanCardCell *c = [tv dequeueReusableCellWithIdentifier:@"pan" forIndexPath:ip];
    c.share = r; c.owner = self;
    return c;
}

- (CGFloat)tableView:(__unused UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)ip {
    id r = LDStore.shared.results[ip.row];
    CGFloat w = self.view.bounds.size.width - 32;
    if ([r isKindOfClass:LDVideoResult.class]) return [LDVideoCardCell height:r width:w];
    return [LDPanCardCell height:r width:w];
}

- (void)push:(UIViewController *)vc {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    UINavigationBarAppearance *ap = UINavigationBarAppearance.new;
    [ap configureWithOpaqueBackground];
    ap.backgroundColor = LDBg;
    ap.shadowColor = UIColor.clearColor;
    ap.titleTextAttributes = @{NSForegroundColorAttributeName: LDText, NSFontAttributeName: [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold]};
    nav.navigationBar.standardAppearance = ap;
    nav.navigationBar.scrollEdgeAppearance = ap;
    nav.navigationBar.tintColor = LDAccent;
    [self presentViewController:nav animated:YES completion:nil];
}

#pragma mark 抽屉

- (void)openDrawer { [self.drawer show]; }

@end

#pragma mark - LDDrawerView

@implementation LDDrawerView {
    BOOL _visible;
}

- (instancetype)initWithOwner:(LDHomeViewController *)owner {
    if (self = [super initWithFrame:CGRectZero]) {
        self.owner = owner;
        self.hidden = YES;
        self.scrim = UIControl.new;
        self.scrim.backgroundColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) {
            return t.userInterfaceStyle == UIUserInterfaceStyleDark
                ? [UIColor colorWithWhite:0 alpha:0.5] : [UIColor colorWithWhite:0 alpha:0.35];
        }];
        [self.scrim addTarget:self action:@selector(hide) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:self.scrim];

        self.panel = UIView.new;
        self.panel.backgroundColor = LDSidebar;
        [self addSubview:self.panel];

        [self buildPanel];
    }
    return self;
}

- (void)buildPanel {
    CGFloat pw = 318;
    CGFloat x = 14;

    // 顶部品牌（固定区）：星芒 + 衬线软件名
    LDSparkView *spark = [[LDSparkView alloc] initWithSize:22];
    spark.frame = CGRectMake(x + 6, 12, 22, 22);
    [self.panel addSubview:spark];
    UILabel *name = UILabel.new;
    name.text = @"链接解析下载器";
    name.font = [UIFont fontWithName:@"SourceSerif4-Semibold" size:18] ?: [UIFont systemFontOfSize:18 weight:UIFontWeightSemibold];
    name.textColor = LDText;
    name.frame = CGRectMake(x + 36, 14, pw - 50, 24);
    [self.panel addSubview:name];

    // 中间可滚动区
    UIScrollView *sv = UIScrollView.new;
    sv.tag = 900;
    sv.showsVerticalScrollIndicator = NO;
    [self.panel addSubview:sv];
    UIView *content = UIView.new;
    content.tag = 901;
    [sv addSubview:content];

    __block CGFloat y = 0;
    void (^item)(NSString *, NSString *, void(^)(void)) = ^(NSString *sym, NSString *title, void(^act)(void)) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(x, y, pw - 28, LDMinTouch);
        b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        b.titleEdgeInsets = UIEdgeInsetsMake(0, 36, 0, 0);
        [b setTitle:title forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:14];
        b.tintColor = LDText;
        [b setImage:[UIImage systemImageNamed:sym] forState:UIControlStateNormal];
        b.imageEdgeInsets = UIEdgeInsetsMake(0, 10, 0, 0);
        b.backgroundColor = UIColor.clearColor;
        b.accessibilityLabel = title;
        [b addTarget:self action:@selector(drawerItem:) forControlEvents:UIControlEventTouchUpInside];
        objc_setAssociatedObject(b, "action", act, OBJC_ASSOCIATION_COPY_NONATOMIC);
        [content addSubview:b];
        y += LDMinTouch;
    };
    item(@"sparkles", @"解析新链接", ^{ /* 关抽屉即回首页输入框 */ });
    item(@"arrow.down.to.line", @"下载", ^{ [self.owner push:LDDownloadsViewController.new]; });
    item(@"clock", @"历史记录", ^{ [self.owner push:LDHistoryViewController.new]; });
    item(@"gearshape", @"设置", ^{ [self.owner push:LDSettingsViewController.new]; });

    void (^section)(NSString *) = ^(NSString *title) {
        UILabel *l = UILabel.new;
        l.text = title;
        l.font = [UIFont systemFontOfSize:11];
        l.textColor = LDText3;
        l.frame = CGRectMake(x + 10, y + 12, pw - 60, 14);
        [content addSubview:l];
        LDMiniButton *plus = [[LDMiniButton alloc] initWithSymbol:@"plus" action:^{ [LDToast show:@"新建分区（演示）"]; }];
        plus.frame = CGRectMake(pw - 50, y + 4, 28, 28);
        [content addSubview:plus];
        y += 34;
    };
    section(@"视频分区");
    for (NSInteger i = LDPlatformBilibili; i <= LDPlatformKuaishou; i++)
        item(@"video", LDPlatformName(i), ^{ [self hide]; });
    section(@"网盘分区");
    for (NSString *engine in @[@"百度网盘", @"夸克网盘", @"123云盘", @"Mega"])
        item(@"cloud", engine, ^{ [self hide]; });
    section(@"最近下载");
    for (LDHistoryItem *h in [LDStore.shared.history subarrayWithRange:NSMakeRange(0, 3)]) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(x, y, pw - 28, 46);
        [b setTitle:h.title forState:UIControlStateNormal];
        b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        b.titleEdgeInsets = UIEdgeInsetsMake(0, 64, 0, 8);
        b.titleLabel.font = [UIFont systemFontOfSize:12.5];
        b.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        b.tintColor = LDText;
        [content addSubview:b];
        y += 48;
    }
    content.frame = CGRectMake(0, 0, pw, y);
    sv.contentSize = CGSizeMake(pw, y);

    // 底部固定栏：解析新链接 + 头像
    UIView *foot = UIView.new;
    foot.tag = 902;
    [self.panel addSubview:foot];
    UIButton *newParse = [UIButton buttonWithType:UIButtonTypeSystem];
    newParse.frame = CGRectMake(x, 10, pw - 28, 44);
    [newParse setTitle:@"＋ 解析新链接" forState:UIControlStateNormal];
    newParse.titleLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
    newParse.backgroundColor = LDPrimary;
    newParse.tintColor = LDPrimaryFg;
    newParse.layer.cornerRadius = 12;
    [newParse addTarget:self action:@selector(hide) forControlEvents:UIControlEventTouchUpInside];
    [foot addSubview:newParse];
    LDAvatarView *av = [[LDAvatarView alloc] initWithName:@"Moyer" size:34];
    av.frame = CGRectMake(x + 6, 0, 34, 34);
    av.hidden = YES;   // 头像与状态文字由底部行展示
    [foot addSubview:av];
    UILabel *who = UILabel.new;
    who.text = @"Moyer · 免费版 · 已登录 B站";
    who.font = [UIFont systemFontOfSize:11.5];
    who.textColor = LDText3;
    who.frame = CGRectMake(x, 58, pw - 28, 14);
    [foot addSubview:who];
}

- (void)drawerItem:(UIButton *)b {
    void (^act)(void) = objc_getAssociatedObject(b, "action");
    [self hide];
    if (act) act();
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.frame = self.superview.bounds;
    CGFloat pw = MIN(318, self.bounds.size.width * 0.82);
    self.scrim.frame = self.bounds;
    self.panel.frame = CGRectMake(_visible ? 0 : -pw, 0, pw, self.bounds.size.height);
    UIScrollView *sv = (UIScrollView *)[self.panel viewWithTag:900];
    UIView *content = [self.panel viewWithTag:901];
    UIView *foot = [self.panel viewWithTag:902];
    CGFloat top = self.window.safeAreaInsets.top > 0 ? self.window.safeAreaInsets.top : 54;
    sv.frame = CGRectMake(0, top + 8, pw, self.bounds.size.height - top - 8 - 76);
    content.frame = CGRectMake(0, 0, pw, content.frame.size.height);
    foot.frame = CGRectMake(0, self.bounds.size.height - 76, pw, 76);
}

- (void)show {
    self.hidden = NO;
    [self layoutIfNeeded];
    _visible = YES;
    self.scrim.alpha = 0;
    [UIView animateWithDuration:0.3
                          delay:0
         usingSpringWithDamping:0.9
          initialSpringVelocity:0.5
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        self.scrim.alpha = 1;
        [self layoutSubviews];
    } completion:nil];
}

- (void)hide {
    _visible = NO;
    [UIView animateWithDuration:0.25 animations:^{
        self.scrim.alpha = 0;
        [self layoutSubviews];
    } completion:^(__unused BOOL done) { self.hidden = YES; }];
}

@end

#pragma mark - LDMiniButton

@implementation LDMiniButton
- (instancetype)initWithSymbol:(NSString *)s action:(void (^)(void))a {
    if (self = [super initWithFrame:CGRectMake(0, 0, 38, 38)]) {
        [self setImage:[UIImage systemImageNamed:s] forState:UIControlStateNormal];
        self.tintColor = LDText3;
        self.tapAction = a;
        [self addTarget:self action:@selector(tap) forControlEvents:UIControlEventTouchUpInside];
        self.accessibilityLabel = s;
    }
    return self;
}
- (void)tap { if (self.tapAction) self.tapAction(); }
@end

#pragma mark - LDVideoCardCell

@interface LDVideoCardCell () {
    UIView *_thumb;
    UILabel *_badge, *_title, *_src, *_size;
    UIButton *_quality;
    LDProgressLine *_progress;
    UILabel *_pct, *_done;
    LDMiniButton *_cover, *_close, *_more;
    LDPrimaryButton *_download;
}
@end

@implementation LDVideoCardCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid {
    if (self = [super initWithStyle:style reuseIdentifier:rid]) {
        self.backgroundColor = UIColor.clearColor;
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.contentView.backgroundColor = UIColor.clearColor;

        LDCardView *card = [[LDCardView alloc] initWithFrame:CGRectMake(0, 0, 10, 10)];
        card.tag = 1;
        [self.contentView addSubview:card];

        _thumb = UIView.new;
        _thumb.layer.cornerRadius = 10;
        _thumb.layer.masksToBounds = YES;
        _thumb.backgroundColor = [UIColor colorWithRed:0.65 green:0.42 blue:0.25 alpha:1];
        [card.content addSubview:_thumb];

        _badge = UILabel.new;
        _badge.font = [UIFont systemFontOfSize:10 weight:UIFontWeightBold];
        _badge.textColor = UIColor.whiteColor;
        _badge.backgroundColor = [UIColor colorWithWhite:0 alpha:0.55];
        _badge.layer.cornerRadius = 5;
        _badge.layer.masksToBounds = YES;
        _badge.textAlignment = NSTextAlignmentCenter;
        [_thumb addSubview:_badge];

        _title = UILabel.new;
        _title.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
        _title.textColor = LDText;
        _title.numberOfLines = 2;
        [card.content addSubview:_title];

        _src = UILabel.new;
        _src.font = [UIFont systemFontOfSize:11.5];
        _src.textColor = LDText3;
        [card.content addSubview:_src];

        _size = UILabel.new;
        _size.font = [UIFont systemFontOfSize:11.5];
        _size.textColor = LDText3;
        [card.content addSubview:_size];

        _quality = [UIButton buttonWithType:UIButtonTypeSystem];
        _quality.layer.cornerRadius = LDButtonRadius;
        _quality.layer.borderWidth = 1;
        _quality.layer.borderColor = LDSeparator.CGColor;
        _quality.tintColor = LDText;
        _quality.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        _quality.titleEdgeInsets = UIEdgeInsetsMake(0, 12, 0, 12);
        _quality.titleLabel.font = [UIFont systemFontOfSize:12.5];
        _quality.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [_quality addTarget:self action:@selector(showQualityMenu) forControlEvents:UIControlEventTouchUpInside];
        [card.content addSubview:_quality];

        _progress = LDProgressLine.new;
        [card.content addSubview:_progress];
        _progress.hidden = YES;

        _pct = UILabel.new;
        _pct.font = [UIFont systemFontOfSize:11];
        _pct.textColor = LDText3;
        _pct.hidden = YES;
        [card.content addSubview:_pct];

        _done = UILabel.new;
        _done.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        _done.textColor = LDOk;
        _done.hidden = YES;
        [card.content addSubview:_done];

        _cover = [[LDMiniButton alloc] initWithSymbol:@"photo" action:^{ [LDToast show:@"封面已保存到相册"]; }];
        _close = [[LDMiniButton alloc] initWithSymbol:@"xmark" action:^{ [self.owner removeVideo:self.result]; }];
        _more = [[LDMiniButton alloc] initWithSymbol:@"ellipsis" action:^{ [self showMore]; }];
        _download = [[LDPrimaryButton alloc] initWithTitle:@"下载" action:^{ [LDStore.shared startVideoDownload:self.result]; }];
        [card.content addSubview:_cover];
        [card.content addSubview:_close];
        [card.content addSubview:_more];
        [card.content addSubview:_download];
    }
    return self;
}

- (void)setResult:(LDVideoResult *)r {
    _result = r;
    _title.text = r.title;
    // 来源：平台色点 + 平台名（单色 logo 的「点」示意）
    NSMutableAttributedString *as = [[NSMutableAttributedString alloc]
        initWithString:[NSString stringWithFormat:@"● %@", LDPlatformName(r.platform)] attributes:@{
            NSForegroundColorAttributeName: LDPlatformDot(r.platform),
            NSFontAttributeName: [UIFont systemFontOfSize:9]
        }];
    [as appendAttributedString:[[NSAttributedString alloc]
        initWithString:[NSString stringWithFormat:@" %@", LDPlatformName(r.platform)] attributes:@{
            NSForegroundColorAttributeName: LDText3,
            NSFontAttributeName: [UIFont systemFontOfSize:11.5]
        }]];
    _src.attributedText = as;
    _size.text = r.sizeSummary;
    _badge.text = r.badge ?: @"";
    _badge.hidden = !r.badge;
    [_quality setTitle:[NSString stringWithFormat:@"%@  ⌄", r.selectedDisplay] forState:UIControlStateNormal];
    BOOL running = r.progress > 0 && r.progress < 1;
    _progress.hidden = !running;
    _pct.hidden = !running;
    if (running) {
        _progress.progress = @(r.progress);
        _pct.text = [NSString stringWithFormat:@"%@ · %.0f%%", r.speed ?: @"", r.progress * 100];
    }
    _done.hidden = !r.verified;
    _done.text = @"✓ 已完成 · 校验通过";
    [_download setTitle:(r.verified ? @"已保存" : (running ? [NSString stringWithFormat:@"%.0f%%", r.progress * 100] : @"下载"))
               forState:UIControlStateNormal];
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    LDCardView *card = (LDCardView *)[self.contentView viewWithTag:1];
    CGFloat w = self.contentView.bounds.size.width;
    CGFloat cellH = self.bounds.size.height;          // 高度由 heightForRow 提供
    card.frame = CGRectMake(0, 0, w, cellH - 8);
    CGFloat pad = 12;
    CGFloat innerW = w - pad * 2;
    CGFloat thumbW = 118, thumbH = 66;
    _thumb.frame = CGRectMake(pad, pad, thumbW, thumbH);
    _badge.frame = CGRectMake(5, 5, thumbW * 0.55, 16);
    CGFloat metaX = pad + thumbW + 12;
    CGFloat metaW = w - metaX - pad;
    CGSize ts = [_title sizeThatFits:CGSizeMake(metaW, 40)];
    _title.frame = CGRectMake(metaX, pad, metaW, MIN(ts.height, 38));
    _src.frame = CGRectMake(metaX, _title.frame.origin.y + _title.frame.size.height + 4, metaW, 14);
    _size.frame = CGRectMake(metaX, _src.frame.origin.y + 17, metaW, 14);
    _quality.frame = CGRectMake(pad, pad + 76, innerW, 42);
    CGFloat rowY = _quality.frame.origin.y + 52;
    BOOL running = _result && _result.progress > 0 && _result.progress < 1;
    BOOL done = _result && _result.verified;
    if (running) { _progress.frame = CGRectMake(pad, rowY, innerW, 4); _pct.frame = CGRectMake(pad, rowY + 8, innerW, 14); rowY += 30; }
    if (done) { _done.frame = CGRectMake(pad, rowY, innerW, 16); rowY += 24; }
    _cover.frame = CGRectMake(pad - 5, rowY, 38, 38);
    _close.frame = CGRectMake(pad + 34, rowY, 38, 38);
    _more.frame = CGRectMake(w - pad - 43, rowY, 38, 38);
    _download.frame = CGRectMake(w / 2 - 44, rowY + (38 - _download.minHeight) / 2, 88, _download.minHeight);
}

+ (CGFloat)height:(LDVideoResult *)r width:(CGFloat)w {
    CGFloat pad = 12;
    CGFloat h = pad + 76 + 42 + 10 + 38 + pad + 8;    // meta 区 76（标题两行+来源+大小）
    if (r.progress > 0 && r.progress < 1) h += 30;
    if (r.verified) h += 24;
    return h;
}

- (void)showQualityMenu {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"清晰度" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSInteger i = 0; i < (NSInteger)_result.formats.count; i++) {
        LDVideoFormat *f = _result.formats[i];
        NSString *mark = i == _result.selected ? @"✓ " : @"";
        NSString *title = [NSString stringWithFormat:@"%@%@", mark, f.display];
        NSInteger captured = i;
        [sheet addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
            _result.selected = captured;
            [_quality setTitle:[NSString stringWithFormat:@"%@  ⌄", _result.selectedDisplay] forState:UIControlStateNormal];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [(UIViewController *)[self.owner topPresented] presentViewController:sheet animated:YES completion:nil];
}

- (void)showMore {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:_result.title message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"分享…" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
        [self.owner shareURL:[NSURL URLWithString:@"https://www.bilibili.com/video/BVdemo"]];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"保存封面到相册" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
        [LDToast show:@"封面已保存到相册"];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"只下载这一段" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
        [LDToast show:@"只下载这一段（演示）"];
    }]];
    UIAlertAction *del = [UIAlertAction actionWithTitle:@"移除这条结果" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *a) {
        [self.owner removeVideo:_result];
    }];
    [sheet addAction:del];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [(UIViewController *)[self.owner topPresented] presentViewController:sheet animated:YES completion:nil];
}

@end

#pragma mark - LDPanCardCell

@interface LDPanCardCell () {
    UIView *_thumb;
    UILabel *_title, *_src, *_warn, *_downloadState;
    UIButton *_qrBtn;
    LDPrimaryButton *_download;
    NSMutableArray<UIButton *> *_checks;
    NSMutableArray<UILabel *> *_fnames, *_fsizes;
    NSMutableArray<UIView *> *_frows;
    UIView *_tree;
    LDProgressLine *_progress;
}
@end

@implementation LDPanCardCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid {
    if (self = [super initWithStyle:style reuseIdentifier:rid]) {
        self.backgroundColor = UIColor.clearColor;
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        LDCardView *card = [[LDCardView alloc] initWithFrame:CGRectZero];
        card.tag = 1;
        [self.contentView addSubview:card];

        _thumb = UIView.new;
        _thumb.backgroundColor = LDThumbBg;
        _thumb.layer.cornerRadius = 10;
        _thumb.layer.masksToBounds = YES;
        UIImageView *cloud = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"cloud"]];
        cloud.tintColor = LDText3;
        cloud.center = CGPointMake(59, 33);
        [_thumb addSubview:cloud];
        [card.content addSubview:_thumb];

        _title = UILabel.new;
        _title.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
        _title.textColor = LDText;
        _title.numberOfLines = 2;
        [card.content addSubview:_title];

        _src = UILabel.new;
        _src.font = [UIFont systemFontOfSize:11.5];
        _src.textColor = LDText3;
        [card.content addSubview:_src];

        _warn = UILabel.new;
        _warn.font = [UIFont systemFontOfSize:12];
        _warn.textColor = LDWarn;
        _warn.backgroundColor = LDWarnBg;
        _warn.layer.cornerRadius = 10;
        _warn.layer.masksToBounds = YES;
        _warn.numberOfLines = 1;
        [card.content addSubview:_warn];

        _qrBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        [_qrBtn setTitle:@"扫码登录" forState:UIControlStateNormal];
        _qrBtn.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        _qrBtn.backgroundColor = LDPrimary;
        _qrBtn.tintColor = LDPrimaryFg;
        _qrBtn.layer.cornerRadius = 8;
        [_qrBtn addTarget:self action:@selector(showQR) forControlEvents:UIControlEventTouchUpInside];
        [card.content addSubview:_qrBtn];

        _tree = UIView.new;
        _tree.layer.cornerRadius = 12;
        _tree.layer.borderWidth = 1;
        _tree.layer.borderColor = LDSeparator.CGColor;
        _tree.layer.masksToBounds = YES;
        [card.content addSubview:_tree];

        _checks = [NSMutableArray new];
        _fnames = [NSMutableArray new];
        _fsizes = [NSMutableArray new];
        _frows = [NSMutableArray new];

        _progress = LDProgressLine.new;
        _progress.hidden = YES;
        [card.content addSubview:_progress];

        _download = [[LDPrimaryButton alloc] initWithTitle:@"下载" action:^{ [LDStore.shared startPanDownload:self.share]; }];
        [card.content addSubview:_download];

        _downloadState = UILabel.new;
        _downloadState.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        _downloadState.textColor = LDOk;
        _downloadState.hidden = YES;
        [card.content addSubview:_downloadState];
    }
    return self;
}

- (void)setShare:(LDPanShare *)p {
    _share = p;
    _title.text = p.title;
    _src.text = [NSString stringWithFormat:@"● %@ · %ld 个文件 · %@", p.engine, (long)p.fileCount, p.totalSize];
    _warn.text = [NSString stringWithFormat:@"  ⚠ 需要登录%@后下载", p.engine];
    _warn.hidden = !p.needsLogin;
    _qrBtn.hidden = !p.needsLogin;
    // 重建文件树
    for (UIView *v in _frows) [v removeFromSuperview];
    [_frows removeAllObjects]; [_checks removeAllObjects]; [_fnames removeAllObjects]; [_fsizes removeAllObjects];
    CGFloat y = 0;
    for (LDPanFileNode *f in p.files) {
        UIView *row = UIView.new;
        row.frame = CGRectMake(0, y, 10, LDMinTouch);
        UIButton *ck = [UIButton buttonWithType:UIButtonTypeCustom];
        ck.frame = CGRectMake(10, 11, 22, 22);
        ck.layer.cornerRadius = 6;
        ck.layer.borderWidth = 1.5;
        ck.layer.borderColor = LDSeparator.CGColor;
        [ck setImage:[UIImage systemImageNamed:@"checkmark"] forState:UIControlStateNormal];
        ck.imageView.contentMode = UIViewContentModeCenter;
        [ck addTarget:self action:@selector(toggleCheck:) forControlEvents:UIControlEventTouchUpInside];
        ck.accessibilityLabel = [NSString stringWithFormat:@"选择 %@", f.name];
        ck.tag = [_frows count];
        [row addSubview:ck];

        UIImageView *ic = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:([f.name hasSuffix:@"/"] ? @"folder" : @"doc")]];
        ic.tintColor = LDText3;
        ic.frame = CGRectMake(40, 14, 15, 15);
        [row addSubview:ic];

        UILabel *nm = UILabel.new;
        nm.text = f.name;
        nm.font = [UIFont systemFontOfSize:13];
        nm.textColor = LDText;
        nm.frame = CGRectMake(62, 0, 10, LDMinTouch);
        [row addSubview:nm];
        [_fnames addObject:nm];

        UILabel *sz = UILabel.new;
        sz.text = f.size ?: @"";
        sz.font = [UIFont systemFontOfSize:11];
        sz.textColor = LDText3;
        sz.textAlignment = NSTextAlignmentRight;
        sz.frame = CGRectMake(10, 0, 10, LDMinTouch);
        [row addSubview:sz];
        [_fsizes addObject:sz];

        UIView *sep = UIView.new;
        sep.backgroundColor = LDSeparator;
        sep.frame = CGRectMake(0, LDMinTouch - 0.5, 10, 0.5);
        [row addSubview:sep];

        [_frows addObject:row];
        [_checks addObject:ck];
        [_tree addSubview:row];
        y += LDMinTouch;
    }
    _progress.hidden = !(p.progress > 0 && p.progress < 1);
    if (p.progress > 0 && p.progress < 1) _progress.progress = @(p.progress);
    _downloadState.hidden = !p.verified;
    _downloadState.text = @"✓ 校验通过（CRC64）";
    [_download setDisabled:p.needsLogin];
    [self updateChecks];
    [self setNeedsLayout];
}

- (void)updateChecks {
    [_checks enumerateObjectsUsingBlock:^(__kindof UIButton *ck, NSUInteger i, __unused BOOL *stop) {
        LDPanFileNode *f = _share.files[i];
        if (f.checked) {
            ck.backgroundColor = LDPrimary;
            ck.tintColor = LDPrimaryFg;
            ck.layer.borderColor = LDPrimary.CGColor;
        } else {
            ck.backgroundColor = UIColor.clearColor;
            ck.tintColor = UIColor.clearColor;
            ck.layer.borderColor = LDSeparator.CGColor;
        }
    }];
}

- (void)toggleCheck:(UIButton *)ck {
    NSInteger i = ck.tag;
    LDPanFileNode *f = _share.files[i];
    f.checked = !f.checked;
    [self updateChecks];
}

- (void)showQR {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"扫码登录 · 百度网盘"
                                 message:@"手机扫不了自己的屏幕：先保存二维码或截屏，再到网盘 App「扫一扫」里从相册选择。（演示：确定即登录成功）"
                          preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"保存二维码到相册" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
        [LDToast show:@"二维码已保存到相册"];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [LDStore.shared markPanLoggedIn:self->_share];
        });
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [(UIViewController *)[self.owner topPresented] presentViewController:alert animated:YES completion:nil];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    LDCardView *card = (LDCardView *)[self.contentView viewWithTag:1];
    CGFloat w = self.contentView.bounds.size.width;
    CGFloat cellH = self.bounds.size.height;          // 高度由 heightForRow 提供
    card.frame = CGRectMake(0, 0, w, cellH - 8);
    CGFloat pad = 12, innerW = w - pad * 2;
    _thumb.frame = CGRectMake(pad, pad, 118, 66);
    CGFloat metaX = pad + 130, metaW = w - metaX - pad;
    CGSize ts = [_title sizeThatFits:CGSizeMake(metaW, CGFLOAT_MAX)];
    _title.frame = CGRectMake(metaX, pad, metaW, MIN(ts.height, 38));
    _src.frame = CGRectMake(metaX, _title.frame.origin.y + _title.frame.size.height + 4, metaW, 14);
    CGFloat y = pad + 72;
    BOOL login = _share && _share.needsLogin;
    if (login) {
        _warn.frame = CGRectMake(pad, y, innerW, 36);
        _qrBtn.frame = CGRectMake(w - pad - 86, y + 4, 78, 28);
        y += 46;
    }
    _tree.frame = CGRectMake(pad, y, innerW, _frows.count * LDMinTouch);
    [_frows enumerateObjectsUsingBlock:^(__kindof UIView *row, NSUInteger i, __unused BOOL *stop) {
        row.frame = CGRectMake(0, i * LDMinTouch, innerW, LDMinTouch);
        UILabel *nm = _fnames[i];
        UILabel *sz = _fsizes[i];
        CGSize ns = [nm.text sizeWithAttributes:@{NSFontAttributeName: nm.font}];
        nm.frame = CGRectMake(62, 0, MIN(ns.width, innerW - 130), LDMinTouch);
        sz.frame = CGRectMake(innerW - 12 - 90, 0, 90, LDMinTouch);
    }];
    y += _frows.count * LDMinTouch + 10;
    if (_share && _share.progress > 0 && _share.progress < 1) {
        _progress.frame = CGRectMake(pad, y, innerW, 4);
        y += 14;
    }
    if (_share && _share.verified) { _downloadState.frame = CGRectMake(pad, y, innerW, 16); y += 24; }
    _download.frame = CGRectMake(w - pad - 88, y, 88, 36);
}

+ (CGFloat)height:(LDPanShare *)p width:(CGFloat)w {
    CGFloat pad = 12;
    CGFloat h = pad + 72;                             // meta 区
    if (p.needsLogin) h += 46;
    h += p.files.count * LDMinTouch + 10 + 36 + pad + 8;
    if (p.progress > 0 && p.progress < 1) h += 14;
    if (p.verified) h += 24;
    return h;
}

@end

#pragma mark - LDHomeViewController 辅助（供 cell 回调）

@interface LDHomeViewController (Helper)
@end

@implementation LDHomeViewController (Helper)

- (void)removeVideo:(LDVideoResult *)v {
    [LDStore.shared removeResult:v];
    [LDToast show:@"已移除"];
}

- (void)removePan:(LDPanShare *)p {
    [LDStore.shared removeResult:p];
    [LDToast show:@"已移除"];
}

- (void)shareURL:(NSURL *)url {
    // 主线程 present；iPad 上 UIActivityViewController 需要 popover 锚点（iPhone 无此要求）
    UIActivityViewController *vc = [[UIActivityViewController alloc] initWithActivityItems:@[url]
                                                                     applicationActivities:nil];
    vc.completionWithItemsHandler = ^(UIActivityType activity, BOOL completed, __unused NSArray *items, NSError *error) {
        // completed == false 是用户取消，不提示；仅真正的失败才提示
        if (error) [LDToast show:[NSString stringWithFormat:@"分享失败：%@", error.localizedDescription]];
    };
    if (vc.popoverPresentationController) {
        vc.popoverPresentationController.sourceView = self.view;
        vc.popoverPresentationController.sourceRect = CGRectMake(self.view.bounds.size.width / 2, 100, 0, 0);
        vc.popoverPresentationController.permittedArrowDirections = UIPopoverArrowDirectionAny;
    }
    [[self topPresented] presentViewController:vc animated:YES completion:nil];
}

- (UIViewController *)topPresented {
    UIViewController *vc = self;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    return vc;
}

@end
