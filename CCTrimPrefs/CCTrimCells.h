#import <Preferences/PSTableCell.h>
#import <Preferences/PSSpecifier.h>
#import <Preferences/PSSwitchTableCell.h>
#import <UIKit/UIKit.h>

// PSSegmentTableCell exists at runtime but has no header in the pinned SDK.
@interface PSSegmentTableCell : PSTableCell
@end

@interface CCTrimSwitchSubtitleCell : PSSwitchTableCell
@end

@interface CCTrimLinkListSubtitleCell : PSTableCell
@end

@interface CCTrimSegmentControlCell : PSSegmentTableCell
@end

@interface CCTrimSegmentSeparatorControlCell : PSSegmentTableCell
@end

// 不再继承 PSSliderTableCell：iOS 16.3 上该私有单元格的布局不可控，
// 改为继承 PSTableCell 并自绘完整滑杆行。
@interface CCTrimSliderCell : PSTableCell
@end

@interface CCTrimColorPickerCell : PSTableCell
@end

@interface CCTrimImagePickerCell : PSTableCell
@end

@interface CCTrimButtonCell : PSTableCell
@end

@interface CCTrimDeveloperCell : PSTableCell
@end

@interface CCTrimToastView : UIView
+ (void)showInView:(UIView *)view title:(NSString *)title subtitle:(NSString *)subtitle success:(BOOL)success;
@end
