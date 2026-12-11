// Pages.m —— 下载 / 历史记录 / 设置 三个二级页
#import "Pages.h"
#import "Model.h"
#import "Theme.h"

#pragma mark 通用：行样式 cell

@interface LDBasicCell : UITableViewCell
- (void)configThumb:(BOOL)hasThumb gradient:(BOOL)gradient title:(NSString *)title sub:(NSString *)sub;
- (void)configProgress:(double)progress status:(NSString *)status;
@property (nonatomic, strong) UIView *thumb;
@property (nonatomic, strong) UILabel *title, *sub, *status;
@property (nonatomic, strong) LDProgressLine *progress;
@end

@implementation LDBasicCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid {
    if (self = [super initWithStyle:style reuseIdentifier:rid]) {
        self.backgroundColor = UIColor.clearColor;
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.contentView.backgroundColor = UIColor.clearColor;

        LDCardView *card = [[LDCardView alloc] initWithFrame:CGRectZero];
        card.tag = 1;
        [self.contentView addSubview:card];

        self.thumb = UIView.new;
        self.thumb.layer.cornerRadius = 8;
        self.thumb.layer.masksToBounds = YES;
        [card.content addSubview:self.thumb];

        self.title = UILabel.new;
        self.title.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
        self.title.textColor = LDText;
        [card.content addSubview:self.title];

        self.sub = UILabel.new;
        self.sub.font = [UIFont systemFontOfSize:11.5];
        self.sub.textColor = LDText3;
        [card.content addSubview:self.sub];

        self.progress = LDProgressLine.new;
        [card.content addSubview:self.progress];

        self.status = UILabel.new;
        self.status.font = [UIFont systemFontOfSize:12];
        self.status.textColor = LDText3;
        self.status.textAlignment = NSTextAlignmentRight;
        [card.content addSubview:self.status];
    }
    return self;
}

- (void)configThumb:(BOOL)hasThumb gradient:(BOOL)gradient title:(NSString *)t sub:(NSString *)s {
    self.thumb.hidden = !hasThumb;
    self.title.text = t;
    self.sub.text = s;
    if (hasThumb && gradient) {
        self.thumb.backgroundColor = [UIColor colorWithRed:0.25 green:0.42 blue:0.3 alpha:1];
    } else if (hasThumb) {
        self.thumb.backgroundColor = LDThumbBg;
        UIImageView *cloud = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"cloud"]];
        cloud.tintColor = LDText3;
        cloud.center = CGPointMake(32, 18);
        [self.thumb addSubview:cloud];
    }
    [self setNeedsLayout];
}

- (void)configProgress:(double)p status:(NSString *)s {
    self.progress.progress = @(p);
    self.status.text = [NSString stringWithFormat:@"%@ · %.0f%%", s, p * 100];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    LDCardView *card = (LDCardView *)[self.contentView viewWithTag:1];
    CGFloat w = self.contentView.bounds.size.width;
    CGFloat h = self.contentView.bounds.size.height - 8;
    card.frame = CGRectMake(0, 0, w, h);
    CGFloat pad = 12;
    self.thumb.frame = CGRectMake(pad, pad, 64, 36);
    CGFloat tx = self.thumb.hidden ? pad : pad + 76;
    self.title.frame = CGRectMake(tx, pad, w - tx - pad, 18);
    self.sub.frame = CGRectMake(tx, pad + 20, w - tx - pad, 14);
    self.progress.frame = CGRectMake(pad, pad + 44, w - pad * 2, 4);
    self.status.frame = CGRectMake(w - pad - 180, pad + 52, 180, 14);
}

+ (CGFloat)height { return 12 + 36 + 22 + 12 + 8; }

@end

#pragma mark - 下载页

@implementation LDDownloadsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"下载";
    self.view.backgroundColor = LDBg;
    UITableView *tv = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    tv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    tv.separatorStyle = UITableViewCellSeparatorStyleNone;
    tv.backgroundColor = UIColor.clearColor;
    tv.dataSource = self; tv.delegate = self;
    tv.contentInset = UIEdgeInsetsMake(8, 0, 20, 0);
    [tv registerClass:LDBasicCell.class forCellReuseIdentifier:@"dl"];
    [self.view addSubview:tv];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"xmark"] style:UIBarButtonItemStylePlain target:self action:@selector(close)];
}

- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }

- (NSInteger)tableView:(__unused UITableView *)tv numberOfRowsInSection:(__unused NSInteger)s {
    return LDStore.shared.downloads.count;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    LDBasicCell *c = [tv dequeueReusableCellWithIdentifier:@"dl" forIndexPath:ip];
    LDDownloadTask *t = LDStore.shared.downloads[ip.row];
    [c configThumb:YES gradient:t.kind == LDDownloadVideo title:t.title sub:t.subtitle];
    [c configProgress:t.progress status:t.status];
    return c;
}

- (CGFloat)tableView:(__unused UITableView *)tv heightForRowAtIndexPath:(__unused NSIndexPath *)ip {
    return [LDBasicCell height];
}

@end

#pragma mark - 历史记录页

@interface LDHistoryViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, assign) NSInteger filter;   // 0全部 1视频 2网盘
@end

@implementation LDHistoryViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"历史记录";
    self.view.backgroundColor = LDBg;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"magnifyingglass"] style:UIBarButtonItemStylePlain target:self action:@selector(close)];

    // 筛选胶囊
    UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[@"全部", @"视频", @"网盘"]];
    seg.selectedSegmentIndex = 0;
    seg.frame = CGRectMake(16, 8, self.view.bounds.size.width - 32, 34);
    seg.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    seg.selectedSegmentTintColor = LDPrimary;
    [seg addTarget:self action:@selector(filterChanged:) forControlEvents:UIControlEventValueChanged];
    seg.accessibilityLabel = @"筛选历史记录";
    [self.view addSubview:seg];

    self.table = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    self.table.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.backgroundColor = UIColor.clearColor;
    self.table.dataSource = self; self.table.delegate = self;
    self.table.contentInset = UIEdgeInsetsMake(54, 0, 20, 0);
    [self.table registerClass:LDBasicCell.class forCellReuseIdentifier:@"h"];
    [self.view addSubview:self.table];
}

- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)filterChanged:(UISegmentedControl *)seg { self.filter = seg.selectedSegmentIndex; [self.table reloadData]; }

- (NSArray *)filtered {
    NSArray *all = LDStore.shared.history;
    if (self.filter == 1) return [all filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"kind == %d", (int)LDHistoryVideo]];
    if (self.filter == 2) return [all filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"kind == %d", (int)LDHistoryPan]];
    return all;
}

- (NSInteger)tableView:(__unused UITableView *)tv numberOfRowsInSection:(__unused NSInteger)s {
    return self.filtered.count;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    LDBasicCell *c = [tv dequeueReusableCellWithIdentifier:@"h" forIndexPath:ip];
    LDHistoryItem *h = self.filtered[ip.row];
    [c configThumb:YES gradient:h.kind == LDHistoryVideo title:h.title sub:[NSString stringWithFormat:@"%@ · %@", h.when, h.detail]];
    c.progress.hidden = YES;
    c.status.hidden = YES;
    return c;
}

- (CGFloat)tableView:(__unused UITableView *)tv heightForRowAtIndexPath:(__unused NSIndexPath *)ip {
    return [LDBasicCell height];
}

@end

#pragma mark - 设置页

/// subtitle 样式（标题 + 灰色说明）
@interface LDSettingsCell : UITableViewCell
@end

@implementation LDSettingsCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid {
    return [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:rid];
}
@end

@interface LDSettingsViewController () <UITableViewDataSource, UITableViewDelegate>
@end

@implementation LDSettingsViewController {
    NSArray *_rows;   // (title, detail, value|nil, switchKey|nil)
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"设置";
    self.view.backgroundColor = LDBg;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"xmark"] style:UIBarButtonItemStylePlain target:self action:@selector(close)];

    UITableView *tv = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleGrouped];
    tv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    tv.backgroundColor = UIColor.clearColor;
    tv.dataSource = self; tv.delegate = self;
    [tv registerClass:LDSettingsCell.class forCellReuseIdentifier:@"s"];
    [self.view addSubview:tv];

    // 账号卡片（大会员黑色胶囊 ↔ Claude Pro）作为 tableHeader
    UIView *header = UIView.new;
    header.frame = CGRectMake(0, 0, self.view.bounds.size.width, 88);
    header.backgroundColor = UIColor.clearColor;
    LDCardView *card = [[LDCardView alloc] initWithFrame:CGRectMake(16, 4, self.view.bounds.size.width - 32, 76)];
    card.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [header addSubview:card];
    LDAvatarView *av = [[LDAvatarView alloc] initWithName:@"Moyer" size:44];
    av.frame = CGRectMake(12, 16, 44, 44);
    [card.content addSubview:av];
    UILabel *nm = UILabel.new;
    nm.text = @"Moyer";
    nm.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    nm.textColor = LDText;
    nm.frame = CGRectMake(64, 16, 80, 18);
    [card.content addSubview:nm];
    UILabel *pro = UILabel.new;
    pro.text = @"大会员";
    pro.font = [UIFont systemFontOfSize:10 weight:UIFontWeightBold];
    pro.textColor = LDPrimaryFg;
    pro.backgroundColor = LDPrimary;
    pro.textAlignment = NSTextAlignmentCenter;
    pro.layer.cornerRadius = 9;
    pro.layer.masksToBounds = YES;
    pro.frame = CGRectMake(148, 16, 46, 18);
    [card.content addSubview:pro];
    UILabel *st = UILabel.new;
    st.text = @"B站账号 · 扫码登录后可下 4K / 杜比视界";
    st.font = [UIFont systemFontOfSize:11.5];
    st.textColor = LDText3;
    st.frame = CGRectMake(64, 40, 240, 14);
    [card.content addSubview:st];
    tv.tableHeaderView = header;

    _rows = @[
        @[@"问候与称呼", @"首页显示问候语", @"Moyer", @""],
        @[@"外观", @"浅色 / 深色 / 跟随系统", @"跟随系统", @""],
        @[@"显示功能说明", @"关掉后选项下的小字不再显示", @"", @"switch"],
        @[@"保存位置", @"下载 / 链接解析下载器", @"", @""],
        @[@"每个文件的连接数", @"多连接分段下载加速，1–32", @"8", @""],
        @[@"同时保存封面", @"把视频封面图存到相册", @"", @"switch"],
        @[@"B站弹幕版", @"把弹幕画进视频，只保留弹幕版", @"", @"switch"],
        @[@"网站登录信息", @"YouTube · X · Instagram · TikTok", @"", @""],
        @[@"网盘账号", @"百度网盘 · 夸克 · 123云盘", @"", @""],
        @[@"Telegram 账号", @"手机号 + 验证码登录", @"", @""],
        @[@"解析内核：检查更新", @"当前版本 1.0 · 点击检查", @"", @""],
        @[@"版本", @"", @"1.0", @""],
    ];
}

- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }

- (NSInteger)tableView:(__unused UITableView *)tv numberOfRowsInSection:(__unused NSInteger)s { return _rows.count; }

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:@"s" forIndexPath:ip];
    NSArray *row = _rows[ip.row];
    c.textLabel.text = row[0];
    c.textLabel.font = [UIFont systemFontOfSize:14];
    c.textLabel.textColor = LDText;
    c.detailTextLabel.text = row[1];
    c.detailTextLabel.font = [UIFont systemFontOfSize:11.5];
    c.detailTextLabel.textColor = LDText3;
    c.imageView.image = nil;
    if ([row[3] isEqualToString:@"switch"]) {
        UISwitch *sw = UISwitch.new;
        sw.onTintColor = LDAccent;
        sw.on = YES;
        sw.accessibilityLabel = row[0];
        c.accessoryView = sw;
        c.accessoryType = UITableViewCellAccessoryNone;
    } else if ([row[2] length]) {
        UILabel *v = UILabel.new;
        v.text = [NSString stringWithFormat:@"%@ ›", row[2]];
        v.font = [UIFont systemFontOfSize:12.5];
        v.textColor = LDText3;
        [v sizeToFit];
        c.accessoryView = v;
        c.accessoryType = UITableViewCellAccessoryNone;
    } else {
        c.accessoryView = nil;
        c.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    c.backgroundColor = LDSurface;
    c.accessibilityLabel = row[0];
    return c;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSString *title = _rows[ip.row][0];
    if ([title isEqualToString:@"外观"]) {
        [LDToast show:@"外观：跟随系统（深浅色由系统控制）"];
    } else {
        [LDToast show:[NSString stringWithFormat:@"%@（演示）", title]];
    }
}

@end
