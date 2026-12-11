// Theme.h —— 颜色令牌（对齐安卓 Theme.kt / 电脑版 theme.py）+ 通用组件
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// 浅色/深色动态色
UIColor *LDColor(uint32_t light, uint32_t dark);

extern UIColor *LDBg, *LDSidebar, *LDSurface, *LDText, *LDText3, *LDBrand,
    *LDAccent, *LDPrimary, *LDPrimaryFg, *LDOk, *LDErr, *LDInfo, *LDWarn,
    *LDWarnBg, *LDSeparator, *LDThumbBg, *LDChipBg;

/// 设计常量（8pt 网格 + 项目圆角）
static const CGFloat LDCardRadius = 16;
static const CGFloat LDButtonRadius = 10;
static const CGFloat LDMinTouch = 44;

#pragma mark - SparkView 星芒（静态 / 思考中一根根伸缩）

@interface LDSparkView : UIView
- (instancetype)initWithSize:(CGFloat)size;
/// YES = 「思考中」动画；NO = 静止
@property (nonatomic, assign) BOOL thinking;
@end

#pragma mark - 图标按钮（44×44 热区，视觉 24）

@interface LDIconButton : UIButton
- (instancetype)initWithSymbol:(NSString *)sfSymbol
                    accessibility:(NSString *)label
                           action:(void (^)(void))action;
- (void)setBadge:(NSInteger)badge;
@property (nonatomic, copy) void (^tapAction)(void);
@end

#pragma mark - 选项胶囊

@interface LDChip : UIControl
- (instancetype)initWithTitle:(NSString *)title;
@property (nonatomic, assign) BOOL on;   // 打开后淡橙
@property (nonatomic, copy) void (^onAction)(void);
@property (nonatomic, strong) UILabel *label;
- (void)updateSize;
@end

#pragma mark - 主按钮（黑底白字 / 深色反色）

@interface LDPrimaryButton : UIButton
- (instancetype)initWithTitle:(NSString *)title action:(void (^)(void))action;
- (void)setDisabled:(BOOL)disabled;
@property (nonatomic, assign) CGFloat minHeight;
@property (nonatomic, copy) void (^tapAction)(void);
@end

#pragma mark - Toast（底部深色胶囊）

@interface LDToast : NSObject
+ (void)show:(NSString *)message;
/// 由 AppDelegate 调用一次，指定 toast 宿主
+ (void)setHostView:(UIView *)view;
@end

#pragma mark - 卡片容器（圆角 16 + 1px 边框）

@interface LDCardView : UIView
@property (nonatomic, readonly) UIView *content;
@end

/// 线性进度条（brand 色，indeterminate 传 nil）
@interface LDProgressLine : UIView
- (instancetype)init;
- (void)setProgress:(nullable NSNumber *)progress;
@property (nonatomic, strong, nullable) NSNumber *progress;
@end

#pragma mark - 头像（陶土橙圆底 + 首字母）

@interface LDAvatarView : UIView
- (instancetype)initWithName:(NSString *)name size:(CGFloat)size;
@end

NS_ASSUME_NONNULL_END
