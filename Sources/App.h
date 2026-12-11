// App.h —— 首页（问候/结果列表 + Composer）+ 抽屉 + 解析结果卡片
#import <UIKit/UIKit.h>
#import "Theme.h"
#import "Model.h"
#import "Pages.h"

@class LDDrawerView;

NS_ASSUME_NONNULL_BEGIN

#pragma mark - 首页

@interface LDHomeViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
- (void)reloadData;
- (void)openDrawer;
@property (nonatomic, strong) LDSparkView *heroSpark;
@property (nonatomic, strong) UILabel *greetingLabel;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UIView *emptyView;
@property (nonatomic, strong) UIView *composer;
@property (nonatomic, strong) UITextField *inputField;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) LDChip *capsChip;
@property (nonatomic, strong) UIButton *drawerBtn;
@property (nonatomic, strong) LDIconButton *dlBtn;
@property (nonatomic, strong) UILabel *titleLabel, *countLabel;
@property (nonatomic, strong) LDDrawerView *drawer;
- (void)toggleSend:(BOOL)hasText;
// 供卡片 cell 回调
- (void)removeVideo:(LDVideoResult *)v;
- (void)removePan:(LDPanShare *)p;
- (void)shareURL:(NSURL *)url;
- (UIViewController *)topPresented;
@end

#pragma mark - 抽屉

@interface LDDrawerView : UIView
- (instancetype)initWithOwner:(LDHomeViewController *)owner;
- (void)show; - (void)hide;
@property (nonatomic, readonly) BOOL visible;
@property (nonatomic, strong) UIControl *scrim;
@property (nonatomic, strong) UIView *panel;
@property (nonatomic, weak) LDHomeViewController *owner;
@end

#pragma mark - 视频卡片 cell

@interface LDVideoCardCell : UITableViewCell
@property (nonatomic, strong) LDVideoResult *result;
@property (nonatomic, weak) LDHomeViewController *owner;
+ (CGFloat)height:(LDVideoResult *)r width:(CGFloat)w;
@end

#pragma mark - 网盘卡片 cell

@interface LDPanCardCell : UITableViewCell
@property (nonatomic, strong) LDPanShare *share;
@property (nonatomic, weak) LDHomeViewController *owner;
+ (CGFloat)height:(LDPanShare *)p width:(CGFloat)w;
@end

#pragma mark - 细节按钮（封面/关闭/更多，38pt）

@interface LDMiniButton : UIButton
- (instancetype)initWithSymbol:(NSString *)s action:(void(^)(void))a;
@property (nonatomic, copy) void(^tapAction)(void);
@end

NS_ASSUME_NONNULL_END
