#import "CCTrimActionButton.h"
#import "CCTrimSettings.h"
#import "CCTrimUtils.h"

static NSArray<NSString *> *CCTrimPowerTitles(void) {
    return @[@"快速注销", @"强制注销", @"重启桌面", @"安全模式", @"重启空间", @"重启设备", @"设备关机", @"取消操作"];
}

static void CCTrimRunPowerAction(NSInteger index) {
    switch (index) {
        case 0: CCTrimRespring(YES); break;
        case 1: CCTrimRespring(NO); break;
        case 2: CCTrimRestartBackboard(); break;
        case 3: CCTrimSafeMode(); break;
        case 4: CCTrimRunCommand(@"/bin/launchctl", @[@"reboot", @"userspace"]); break;
        case 5: CCTrimRebootDevice(NO); break;
        case 6: CCTrimRebootDevice(YES); break;
        default: break;
    }
}

@implementation CCTrimActionButton

- (instancetype)initWithFrame:(CGRect)frame {
    return [self initWithFrame:frame rightButton:NO];
}

- (instancetype)initWithFrame:(CGRect)frame rightButton:(BOOL)rightButton {
    self = [super initWithFrame:frame];
    if (self) {
        _isRightButton = rightButton;
        CGFloat size = MAX([[CCTrimSettings sharedInstance] buttonIconSize], 5);
        UIImage *image = [UIImage systemImageNamed:rightButton ? @"power.circle" : @"gearshape.2"];
        if (image) {
            image = [image imageByApplyingSymbolConfiguration:
                [UIImageSymbolConfiguration configurationWithPointSize:size weight:UIImageSymbolWeightMedium]];
        }
        [self setImage:image forState:UIControlStateNormal];
        self.tintColor = [UIColor whiteColor];
        self.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.14];
        self.clipsToBounds = YES;
        [self addTarget:self action:@selector(buttonClicked) forControlEvents:UIControlEventTouchUpInside];
        if (@available(iOS 14.0, *)) {
            [self addInteraction:[[UIContextMenuInteraction alloc] initWithDelegate:self]];
        }
    }
    return self;
}

- (void)buttonClicked {
    if (![[CCTrimSettings sharedInstance] enabledActionsButton]) return;
    if (!self.isRightButton) {
        NSURL *url = [NSURL URLWithString:@"prefs:root=ControlCenter&path=CUSTOMIZE_CONTROLS"];
        if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        return;
    }
    UIWindow *window = [[UIApplication sharedApplication] keyWindow];
    UIViewController *presenter = window.rootViewController;
    while (presenter.presentedViewController) presenter = presenter.presentedViewController;
    if (!presenter) return;

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"CCTrim 电源选项"
                                                                   message:nil
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    alert.popoverPresentationController.sourceView = self;
    alert.popoverPresentationController.sourceRect = self.bounds;
    NSArray<NSString *> *titles = CCTrimPowerTitles();
    for (NSInteger i = 0; i < titles.count; i++) {
        UIAlertActionStyle style = (i == 6) ? UIAlertActionStyleDestructive :
                                   (i == 7) ? UIAlertActionStyleCancel : UIAlertActionStyleDefault;
        [alert addAction:[UIAlertAction actionWithTitle:titles[i] style:style
                                              handler:^(__kindof UIAlertAction *a) {
            (void)a; CCTrimRunPowerAction(i);
        }]];
    }
    [presenter presentViewController:alert animated:YES completion:nil];
}

- (UIContextMenuConfiguration *)contextMenuInteraction:(id<UIContextMenuInteractionDelegate>)interaction
                       configurationForMenuAtLocation:(CGPoint)location {
    (void)interaction; (void)location;
    if (!self.isRightButton || ![[CCTrimSettings sharedInstance] enabledActionsButton]) return nil;
    NSArray<NSString *> *symbols = @[@"rays", @"arrow.clockwise.circle", @"apps.ipad", @"shield.lefthalf.filled",
                                     @"exclamationmark.arrow.triangle.2.circlepath", @"power", @"power.circle", @"trash.slash"];
    NSArray<NSString *> *titles = CCTrimPowerTitles();
    NSMutableArray<UIAction *> *actions = [NSMutableArray array];
    for (NSInteger i = 0; i < titles.count; i++) {
        UIAction *action = [UIAction actionWithTitle:titles[i]
                                              image:[UIImage systemImageNamed:symbols[i]]
                                         identifier:[NSString stringWithFormat:@"power.%ld", (long)i]
                                            handler:^(__kindof UIAction *a) {
            (void)a; CCTrimRunPowerAction(i);
        }];
        if (i == 6) action.attributes = UIMenuElementAttributesDestructive;
        [actions addObject:action];
    }
    return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil
                                                    actionProvider:^UIMenu *(NSArray<UIMenuElement *> *suggested) {
        (void)suggested;
        return [UIMenu menuWithTitle:@"CCTrim 电源选项" children:actions];
    }];
}

@end
