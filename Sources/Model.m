// Model.m —— 模型实现 + Mock 引擎
#import "Model.h"
#import "Theme.h"

NSString *LDPlatformName(LDPlatform p) {
    switch (p) {
        case LDPlatformBilibili: return @"B站";
        case LDPlatformX:        return @"X · Twitter";
        case LDPlatformYouTube:  return @"YouTube";
        case LDPlatformDouyin:   return @"抖音";
        case LDPlatformKuaishou: return @"快手";
    }
    return @"";
}

UIColor *LDPlatformDot(LDPlatform p) {
    switch (p) {
        case LDPlatformBilibili: return LDColor(0x23ADE5, 0x23ADE5);
        case LDPlatformX:        return LDColor(0x141413, 0xFAF9F5);
        case LDPlatformYouTube:  return LDColor(0xFF0033, 0xFF0033);
        case LDPlatformDouyin:   return LDColor(0x161823, 0xFAF9F5);
        case LDPlatformKuaishou: return LDColor(0xFF4906, 0xFF4906);
    }
    return UIColor.clearColor;
}

@implementation LDVideoFormat
- (NSString *)display { return [NSString stringWithFormat:@"%@ · %@", self.label, self.detail]; }
@end

@implementation LDVideoResult
- (NSString *)selectedDisplay {
    return self.formats.count > self.selected ? self.formats[self.selected].display : @"选择清晰度";
}
@end

@implementation LDPanFileNode @end
@implementation LDPanShare @end
@implementation LDDownloadTask @end
@implementation LDHistoryItem @end

#pragma mark - LDStore

@implementation LDStore {
    BOOL _panLoggedIn;
}

+ (instancetype)shared {
    static LDStore *s; static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [self new]; });
    return s;
}

- (instancetype)init {
    if (self = [super init]) {
        self.results = @[];
        self.downloadBadge = 3;
        // 预置下载任务（演示）
        NSMutableArray *dl = [NSMutableArray new];
        [dl addObject:[self taskKind:LDDownloadVideo title:@"World's Hidden Wonders 12K HDR Dolby Vision"
                             subtitle:@"YouTube · 4320p60 HDR · 51.5 Mbps" progress:0.68 status:@"8 连接 · 11.2 MB/s"]];
        [dl addObject:[self taskKind:LDDownloadVideo title:@"Color Burst HDR Dolby Vision™ 12K 60FPS"
                             subtitle:@"YouTube · 8K · 49.7 Mbps" progress:0.34 status:@"8 连接 · 9.8 MB/s"]];
        [dl addObject:[self taskKind:LDDownloadPan title:@"4K 演示资源合集（3 个文件）"
                             subtitle:@"百度网盘 · 批次 · 2/3 个文件" progress:0.52 status:@"2.1 MB/s"]];
        self.downloads = dl;
        self.history = @[
            [self histKind:LDHistoryVideo title:@"World's Hidden Wonders 12K HDR Dolby Vision" when:@"昨天 22:41" detail:@"YouTube · 已下载 2 次"],
            [self histKind:LDHistoryPan title:@"4K 演示资源合集" when:@"昨天 21:15" detail:@"百度网盘 · 3 个文件 4.0 GB"],
            [self histKind:LDHistoryVideo title:@"Color Burst HDR Dolby Vision™ 12K 60FPS" when:@"周一" detail:@"YouTube"],
            [self histKind:LDHistoryVideo title:@"Ultra 16K OLED 3 FPS Video" when:@"周日" detail:@"YouTube"],
        ];
    }
    return self;
}

- (LDDownloadTask *)taskKind:(LDDownloadKind)k title:(NSString *)t subtitle:(NSString *)s progress:(double)p status:(NSString *)st {
    LDDownloadTask *task = LDDownloadTask.new; task.kind = k; task.title = t; task.subtitle = s; task.progress = p; task.status = st; return task;
}
- (LDHistoryItem *)histKind:(LDHistoryKind)k title:(NSString *)t when:(NSString *)w detail:(NSString *)d {
    LDHistoryItem *h = LDHistoryItem.new; h.kind = k; h.title = t; h.when = w; h.detail = d; return h;
}

- (void)notify { if (self.onChange) dispatch_async(dispatch_get_main_queue(), self.onChange); }

- (void)submit:(NSString *)text completion:(void (^)(NSInteger))done {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        NSMutableArray *r = [NSMutableArray arrayWithArray:self.results];
        [r insertObject:[self mockVideo1] atIndex:0];
        [r insertObject:[self mockVideo2] atIndex:1];
        [r insertObject:[self mockPan] atIndex:2];
        self.results = r;
        [self notify];
        if (done) done(r.count);
    });
}

- (LDVideoResult *)mockVideo1 {
    LDVideoResult *v = LDVideoResult.new;
    v.title = @"【4K 杜比视界 · 全景声】你的名字 10 周年纪念版";
    v.sizeSummary = @"4120p60 HDR · AV1 · 51.5 Mbps · 4.2 GB";
    v.badge = @"杜比视界"; v.platform = LDPlatformBilibili;
    LDVideoFormat *f1 = LDVideoFormat.new; f1.label = @"杜比视界 4K 120帧"; f1.detail = @"H.265 · 19.8 Mbps · 918 MB";
    LDVideoFormat *f2 = LDVideoFormat.new; f2.label = @"1080P 高清"; f2.detail = @"H.264 · 2.5 Mbps · 124.4 MB";
    LDVideoFormat *f3 = LDVideoFormat.new; f3.label = @"720P 高清"; f3.detail = @"H.264 · 807 kbps · 39.8 MB";
    LDVideoFormat *f4 = LDVideoFormat.new; f4.label = @"仅音轨 FLAC 无损"; f4.detail = @"1.4 Mbps · 70.8 MB";
    v.formats = @[f1, f2, f3, f4]; v.selected = 0;
    return v;
}

- (LDVideoResult *)mockVideo2 {
    LDVideoResult *v = LDVideoResult.new;
    v.title = @"真实4K视频 超高杜比视界 HDR OLED 演示片";
    v.sizeSummary = @"4320p60 HDR · AV1 · 49.7 Mbps · 4.1 GB";
    v.badge = @"杜比视界"; v.platform = LDPlatformBilibili;
    LDVideoFormat *f1 = LDVideoFormat.new; f1.label = @"HDR 真彩 4K 60帧"; f1.detail = @"H.265 · 14.2 Mbps · 656 MB";
    LDVideoFormat *f2 = LDVideoFormat.new; f2.label = @"1080P 高清"; f2.detail = @"H.264 · 2.2 Mbps · 110 MB";
    v.formats = @[f1, f2]; v.selected = 0;
    return v;
}

- (LDPanShare *)mockPan {
    LDPanShare *p = LDPanShare.new;
    p.title = @"4K 演示资源合集"; p.engine = @"百度网盘"; p.fileCount = 3; p.totalSize = @"4.0 GB";
    p.needsLogin = YES;
    LDPanFileNode *a = LDPanFileNode.new; a.name = @"杜比视界演示.mp4"; a.size = @"2.6 GB";
    LDPanFileNode *b = LDPanFileNode.new; b.name = @"HDR 素材包.zip"; b.size = @"1.4 GB";
    LDPanFileNode *c = LDPanFileNode.new; c.name = @"使用说明.txt"; c.size = @"12 KB";
    p.files = @[a, b, c];
    return p;
}

- (void)startVideoDownload:(LDVideoResult *)v {
    if (v.progress > 0 && v.progress < 1) return;
    v.progress = 0.001;
    v.speed = @"正在下载 · 8 连接 · 11.2 MB/s";
    [self notify];
    [self animateProgress:^double(double p) { return MIN(1, p + (arc4random_uniform(60) + 20) / 1000.0); }
        completion:^{ [LDToast show:@"已保存到「下载 / 链接解析下载器」"]; }];
}

- (void)startPanDownload:(LDPanShare *)p {
    BOOL any = NO;
    for (LDPanFileNode *f in p.files) if (f.checked) { any = YES; break; }
    if (!any && p.needsLogin) { [LDToast show:@"请先登录并勾选要下载的文件"]; return; }
    if (p.progress > 0 && p.progress < 1) return;
    p.progress = 0.001;
    [self notify];
    [self animateProgress:^double(double pr) { return MIN(1, pr + (arc4random_uniform(70) + 20) / 1000.0); }
        completion:^{ [LDToast show:@"✓ 校验通过（CRC64）"]; }];
}

/// 模拟下载进度（对接内核后由下载服务推送更新）
- (void)animateProgress:(double(^)(double))step completion:(void(^)(void))done {
    NSTimer *timer = [NSTimer timerWithTimeInterval:0.26 repeats:YES block:^(NSTimer *t) {
        BOOL anyActive = NO;
        NSMutableArray *dl = [NSMutableArray array];
        for (LDDownloadTask *task in self.downloads) {
            if (task.progress > 0 && task.progress < 1) task.progress = MIN(1, task.progress + 0.004);
            [dl addObject:task];
        }
        self.downloads = dl;
        for (id r in self.results) {
            if ([r isKindOfClass:LDVideoResult.class]) {
                LDVideoResult *v = r;
                if (v.progress > 0 && v.progress < 1) {
                    v.progress = step(v.progress);
                    if (v.progress >= 1) { v.progress = 1; v.speed = nil; v.verified = YES; }
                    anyActive = YES;
                }
            } else if ([r isKindOfClass:LDPanShare.class]) {
                LDPanShare *p = r;
                if (p.progress > 0 && p.progress < 1) {
                    p.progress = step(p.progress);
                    if (p.progress >= 1) { p.progress = 1; p.verified = YES; }
                    anyActive = YES;
                }
            }
        }
        [self notify];
        if (!anyActive) { [t invalidate]; if (done) done(); }
    }];
    [[NSRunLoop mainRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
}

- (void)markPanLoggedIn:(LDPanShare *)p {
    p.needsLogin = NO; _panLoggedIn = YES;
    [self notify];
    [LDToast show:@"登录成功"];
}

- (void)removeResult:(id)result {
    NSMutableArray *r = [NSMutableArray arrayWithArray:self.results];
    [r removeObject:result];
    self.results = r;
    [self notify];
}

- (void)resetDemo {
    self.results = @[];
    [self notify];
}

+ (NSString *)greeting {
    NSDateComponents *c = [[NSCalendar currentCalendar] components:NSCalendarUnitHour | NSCalendarUnitWeekday fromDate:NSDate.date];
    NSString *base;
    int h = (int)c.hour;
    if (h < 5) base = @"夜深了"; else if (h < 11) base = @"早上好";
    else if (h < 14) base = @"中午好"; else if (h < 18) base = @"下午好"; else base = @"晚上好";
    NSString *wd[] = {@"周日", @"周一", @"周二", @"周三", @"周四", @"周五", @"周六"};
    NSString *text = (arc4random_uniform(5) == 0) ? [NSString stringWithFormat:@"%@快乐", wd[(int)c.weekday - 1]] : base;
    return [NSString stringWithFormat:@"%@，Moyer", text];
}

@end
