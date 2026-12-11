// Pages.h —— 下载 / 历史 / 设置 三个二级页
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface LDDownloadsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@end

@interface LDHistoryViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@end

@interface LDSettingsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@end

NS_ASSUME_NONNULL_END
