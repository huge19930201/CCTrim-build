#import <UIKit/UIKit.h>

@interface CCTrimActionButton : UIButton

@property (nonatomic, assign) BOOL isRightButton;

- (instancetype)initWithFrame:(CGRect)frame rightButton:(BOOL)rightButton;
- (void)buttonClicked;
- (UIContextMenuConfiguration *)contextMenuInteraction:(id<UIContextMenuInteractionDelegate>)interaction
                       configurationForMenuAtLocation:(CGPoint)location;

@end
