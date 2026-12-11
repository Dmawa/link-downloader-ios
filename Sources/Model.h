// Model.h —— 数据模型（对齐安卓 MainViewModel 数据层）+ Mock 解析引擎
#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 平台（点色只用于「来源」小圆点）
typedef NS_ENUM(NSInteger, LDPlatform) {
    LDPlatformBilibili, LDPlatformX, LDPlatformYouTube, LDPlatformDouyin, LDPlatformKuaishou
};
NSString *LDPlatformName(LDPlatform p);
UIColor *LDPlatformDot(LDPlatform p);

@interface LDVideoFormat : NSObject
@property (nonatomic, copy) NSString *label, *detail;
- (NSString *)display;
@end

@interface LDVideoResult : NSObject
@property (nonatomic, copy) NSString *title, *sizeSummary;
@property (nonatomic, nullable, copy) NSString *badge;   // 缩略图角标
@property (nonatomic, assign) LDPlatform platform;
@property (nonatomic, copy) NSArray<LDVideoFormat *> *formats;
@property (nonatomic, assign) NSInteger selected;
@property (nonatomic, assign) double progress;           // 0=未开始，0..1 中，1 完成
@property (nonatomic, copy, nullable) NSString *speed;
@property (nonatomic, assign) BOOL verified;
- (NSString *)selectedDisplay;
@end

@interface LDPanFileNode : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, nullable, copy) NSString *size;
@property (nonatomic, assign) BOOL checked;
@end

@interface LDPanShare : NSObject
@property (nonatomic, copy) NSString *title, *engine;
@property (nonatomic, assign) NSInteger fileCount;
@property (nonatomic, copy) NSString *totalSize;
@property (nonatomic, assign) BOOL needsLogin, verified;
@property (nonatomic, copy) NSArray<LDPanFileNode *> *files;
@property (nonatomic, assign) double progress;
@end

typedef NS_ENUM(NSInteger, LDDownloadKind) { LDDownloadVideo, LDDownloadPan };
typedef NS_ENUM(NSInteger, LDHistoryKind) { LDHistoryVideo, LDHistoryPan };

@interface LDDownloadTask : NSObject
@property (nonatomic, assign) LDDownloadKind kind;
@property (nonatomic, copy) NSString *title, *subtitle, *status;
@property (nonatomic, assign) double progress;
@end

@interface LDHistoryItem : NSObject
@property (nonatomic, assign) LDHistoryKind kind;
@property (nonatomic, copy) NSString *title, *when, *detail;
@end

/// 全局数据中心（订阅 block 在主线程回调）
@interface LDStore : NSObject
+ (instancetype)shared;
@property (nonatomic, copy) NSArray<id> *results;         // LDVideoResult | LDPanShare
@property (nonatomic, copy) NSArray<LDDownloadTask *> *downloads;
@property (nonatomic, copy) NSArray<LDHistoryItem *> *history;
@property (nonatomic, assign) NSInteger downloadBadge;
@property (nonatomic, copy) void (^onChange)(void);
/// 解析（Mock：1.2s 后插入预置结果，completion 主线程）
- (void)submit:(NSString *)text completion:(void(^)(NSInteger count))done;
- (void)startVideoDownload:(LDVideoResult *)v;
- (void)startPanDownload:(LDPanShare *)p;
- (void)markPanLoggedIn:(LDPanShare *)p;
- (void)removeResult:(id)result;
- (void)resetDemo;
/// 问候语（时段 + 星期随机，规则同 Greetings.kt）
+ (NSString *)greeting;
@end

NS_ASSUME_NONNULL_END
