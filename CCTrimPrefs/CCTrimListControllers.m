#import "CCTrimListControllers.h"
#import "CCTrimCells.h"
#import "CCTrimCardCells.h"
#import "CCTrimPrefsDiag.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <spawn.h>

extern char **environ;

static NSString *const kCCTrimDomain = @"com.cctrim.prefs";
static NSString *const kCCTrimReload = @"com.cctrim.prefs.reload";
static NSString *const kCCTrimDiagDir = @"/var/mobile/Library/CCTrim/diag";

// iOS 16 的 PSListController 没有公开的 -tableView 方法：表格保存在私有
// _tableView ivar 里，直接写 self.tableView 会抛
// "-[CCTrimRootListController tableView]: unrecognized selector" 并闪退。
// 统一走这里按「公开 getter → self.view → _tableView ivar → 子视图」顺序取。
static UITableView *CCTrimTableViewForController(PSListController *controller) {
    if (!controller) return nil;
    if ([controller respondsToSelector:@selector(tableView)]) {
        id value = ((id (*)(id, SEL))objc_msgSend)(controller, @selector(tableView));
        if ([value isKindOfClass:UITableView.class]) return (UITableView *)value;
    }
    if (controller.isViewLoaded && [controller.view isKindOfClass:UITableView.class])
        return (UITableView *)controller.view;
    for (Class cls = [controller class]; cls && cls != [UIViewController class]; cls = class_getSuperclass(cls)) {
        unsigned int count = 0;
        Ivar *ivars = class_copyIvarList(cls, &count);
        UITableView *found = nil;
        for (unsigned int i = 0; i < count; ++i) {
            const char *type = ivar_getTypeEncoding(ivars[i]);
            if (!type || strstr(type, "UITableView") == NULL) continue;
            @try {
                id value = object_getIvar(controller, ivars[i]);
                if ([value isKindOfClass:UITableView.class]) { found = (UITableView *)value; break; }
            } @catch (__unused NSException *exception) {}
        }
        free(ivars);
        if (found) return found;
    }
    if (controller.isViewLoaded) {
        NSMutableArray<UIView *> *stack = [NSMutableArray arrayWithObject:controller.view];
        while (stack.count) {
            UIView *v = stack.lastObject;
            [stack removeLastObject];
            if ([v isKindOfClass:UITableView.class]) return (UITableView *)v;
            [stack addObjectsFromArray:v.subviews];
        }
    }
    return nil;
}

static void CCTrimOpenDiagFolderFrom(UIViewController *host) {
    NSArray<NSString *> *candidates = @[
        @"filza:///var/mobile/Library/CCTrim/diag/",
        @"filza:///private/var/mobile/Library/CCTrim/diag/",
        @"filza:///tmp/"
    ];
    __block NSUInteger idx = 0;
    __block void (^tryNext)(void);
    __weak UIViewController *weakHost = host;
    tryNext = ^{
        if (idx >= candidates.count) {
            tryNext = nil;
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"未检测到 Filza"
                message:@"请用 Filza 文件管理器打开：\n/var/mobile/Library/CCTrim/diag\n若该目录为空，再看 /tmp/cctrim_diag_*.txt"
                preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
            UIViewController *h = weakHost;
            if (h) [h presentViewController:alert animated:YES completion:nil];
            return;
        }
        NSURL *url = [NSURL URLWithString:candidates[idx++]];
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:^(BOOL success) {
            if (!success) tryNext();
        }];
    };
    tryNext();
}

static NSArray<NSString *> *CCTrimDiagLogFiles(void) {
    NSMutableArray<NSString *> *files = [NSMutableArray array];
    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSString *dir in @[kCCTrimDiagDir, @"/tmp"]) {
        NSArray<NSString *> *names = [[fm contentsOfDirectoryAtPath:dir error:nil]
            sortedArrayUsingSelector:@selector(compare:)];
        for (NSString *n in names) {
            if ([n hasPrefix:@"cctrim_diag_"] && [n hasSuffix:@".txt"]) {
                NSString *full = [dir stringByAppendingPathComponent:n];
                if (![files containsObject:full]) [files addObject:full];
            }
        }
    }
    NSString *trace = @"/tmp/cctrim_prefs_trace.txt";
    if ([fm fileExistsAtPath:trace]) [files addObject:trace];
    return files;
}

@interface CCTrimDiagViewController : UIViewController
@property (nonatomic, copy) NSString *reportText;
@property (nonatomic, copy) NSArray<NSString *> *reportFiles;
@end

@implementation CCTrimDiagViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"诊断报告";
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    UITextView *tv = [[UITextView alloc] initWithFrame:self.view.bounds];
    tv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    tv.editable = NO;
    tv.selectable = YES;
    tv.alwaysBounceVertical = YES;
    tv.textContainerInset = UIEdgeInsetsMake(12, 12, 24, 12);
    tv.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
    tv.text = self.reportText.length ? self.reportText : @"暂无诊断数据";
    [self.view addSubview:tv];
    if (@available(iOS 14.0, *)) {
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]
            initWithImage:[UIImage systemImageNamed:@"square.and.arrow.up"]
                    style:UIBarButtonItemStylePlain
                   target:self
                   action:@selector(_cctrimShare)];
    }
}

- (void)_cctrimShare {
    NSMutableArray *items = [NSMutableArray array];
    for (NSString *path in self.reportFiles) {
        NSURL *u = [NSURL fileURLWithPath:path];
        if (u) [items addObject:u];
    }
    if (items.count == 0) items = [@[self.reportText ?: @""] mutableCopy];
    UIActivityViewController *av = [[UIActivityViewController alloc] initWithActivityItems:items
                                                                      applicationActivities:nil];
    av.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItem;
    [self presentViewController:av animated:YES completion:nil];
}

@end

// PSGroupCell 在 Preferences 里是「分组头」，不占表格行号；行号只数非分组
// specifier。所以 (section,row) → specifier 必须先按分组把 specifiers 切成
// 若干段，再落到该段第 row 个元素。以前直接 specs[indexPath.row] 会整体错开
// 一位（首页 9 项里第 0 项是 PSGroupCell，结果 0 行拿到 0 高度的分组头，
// 其余行高全错位）。这里不再调用 controller 的 tableView:numberOfRowsInSection:。
static NSMutableArray<NSMutableArray<PSSpecifier *> *> *CCTrimSpecifierSections(PSListController *controller) {
    NSMutableArray *sections = [NSMutableArray array];
    NSMutableArray *current = nil;
    for (PSSpecifier *spec in controller.specifiers) {
        id cell = [spec propertyForKey:@"cell"];
        BOOL isGroup = [cell isKindOfClass:NSString.class] && [(NSString *)cell isEqualToString:@"PSGroupCell"];
        if (isGroup) {
            current = [NSMutableArray array];
            [sections addObject:current];
        } else {
            if (!current) {
                current = [NSMutableArray array];
                [sections addObject:current];
            }
            [current addObject:spec];
        }
    }
    return sections;
}

static PSSpecifier *CCTrimSpecifierForIndexPath(PSListController *controller,
                                                UITableView *tableView,
                                                NSIndexPath *indexPath) {
    (void)tableView;
    if (!controller || !indexPath) return nil;
    NSArray<NSArray<PSSpecifier *> *> *sections = CCTrimSpecifierSections(controller);
    if (indexPath.section < 0 || indexPath.section >= (NSInteger)sections.count) return nil;
    NSArray<PSSpecifier *> *rows = sections[indexPath.section];
    if (indexPath.row < 0 || indexPath.row >= (NSInteger)rows.count) return nil;
    return rows[indexPath.row];
}

@implementation CCTrimBaseListController

- (NSMutableArray *)specifiersFromPlist:(NSString *)plistName {
    NSMutableArray *items = [[self loadSpecifiersFromPlistName:plistName target:self] mutableCopy];
    return items ?: [NSMutableArray array];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    CCTrimPrefsTrace(@"%@ viewDidLoad begin specs=%lu", NSStringFromClass(self.class),
                     (unsigned long)self.specifiers.count);
    UITableView *tableView = CCTrimTableViewForController(self);
    if (tableView) {
        NSInteger sections = [tableView numberOfSections];
        NSInteger rows0 = sections > 0 ? [tableView numberOfRowsInSection:0] : -1;
        CCTrimPrefsTrace(@"%@ table sections=%ld rows0=%ld", NSStringFromClass(self.class),
                         (long)sections, (long)rows0);
    }
    if (tableView) {
        tableView.backgroundColor = CCTrimCanvasColor();
        tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
        if (@available(iOS 15.0, *)) tableView.sectionHeaderTopPadding = 0;
    } else {
        CCTrimPrefsTrace(@"%@ tableView unavailable in viewDidLoad", NSStringFromClass(self.class));
    }
    CCTrimPrefsTrace(@"%@ viewDidLoad end", NSStringFromClass(self.class));
}

// Detail pages: every normal row becomes its own rounded card.
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [super tableView:tableView cellForRowAtIndexPath:indexPath];
    if (!cell) return cell;
    if ([cell isKindOfClass:[CCTrimCardHeaderCell class]] ||
        [cell isKindOfClass:[CCTrimCardEntryCell class]] ||
        [cell isKindOfClass:[CCTrimCardFooterCell class]]) {
        return cell;
    }
    Class groupCellClass = NSClassFromString(@"PSGroupCell");
    if (groupCellClass && [cell isKindOfClass:groupCellClass]) return cell;
    NSInteger rows = [self tableView:tableView numberOfRowsInSection:indexPath.section];
    CCTrimInstallCardBackground(cell, indexPath.row == 0, indexPath.row == rows - 1);
    return cell;
}

// 自绘 CCTrimSliderCell 内容为「标题 + 数值 / 滑杆 / 说明」三行，
// 最低需要 84pt；1.0.7 回退后 plist 的 cell 已改成 PSTableCell，
// 必须同时按 cellClass 判定，否则会落回 44pt 导致标题与说明被裁切。
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    PSSpecifier *spec = CCTrimSpecifierForIndexPath(self, tableView, indexPath);
    NSString *cellType = [spec propertyForKey:@"cell"];
    NSString *cellClass = [spec propertyForKey:@"cellClass"];
    CGFloat height = 44.0;
    if ([cellClass isEqualToString:@"CCTrimSliderCell"]) {
        height = 96.0;
    } else if ([cellType isEqualToString:@"PSSliderCell"]) {
        height = 88.0;
    } else {
        id h = [spec propertyForKey:@"height"];
        if ([h respondsToSelector:@selector(floatValue)]) height = [h floatValue];
    }
    static NSMutableSet *loggedRows = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ loggedRows = [NSMutableSet set]; });
    NSString *sig = [NSString stringWithFormat:@"%@/%ld-%ld", NSStringFromClass(self.class),
                     (long)indexPath.section, (long)indexPath.row];
    if (![loggedRows containsObject:sig] && loggedRows.count < 40) {
        [loggedRows addObject:sig];
        CCTrimPrefsTrace(@"height %@ cell=%@ class=%@ spec=%@ -> %.0f", sig,
                         cellType ?: @"(nil)", cellClass ?: @"(nil)",
                         ([spec propertyForKey:@"label"] ?: [spec propertyForKey:@"titleText"]) ?: @"(nil)",
                         height);
    }
    return height;
}

- (NSArray *)specifiers {
    if (!_specifiers) {
        NSDictionary *map = @{
            @"CCTrimRootListController": @"CCTrim",
            @"CCTrimTuneListController": @"TUNE",
            @"CCTrimReservedListController": @"RESERVED",
            @"CCTrimBorderListController": @"BORDER",
            @"CCTrimRadiusListController": @"RADIUS",
            @"CCTrimPercentageListController": @"PERCENTAGE",
            @"CCTrimMediaLayoutListController": @"MEDIALAYOUT",
            @"CCTrimModulesListController": @"MODULES",
            @"CCTrimOtherListController": @"OTHER",
            @"CCTrimSystemListController": @"SYSTEM",
            @"CCTrimConnectivityModuleColorListController": @"MODULECOLOR",
            @"CCTrimBackgroundListController": @"BACKGROUND"
        };
        NSString *name = map[NSStringFromClass(self.class)] ?: NSStringFromClass(self.class);
        _specifiers = [self specifiersFromPlist:name];
    }
    return _specifiers;
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (key.length == 0) {
        [super setPreferenceValue:value specifier:specifier];
        return;
    }
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:kCCTrimDomain];
    [defaults setObject:value forKey:key];
    [defaults synchronize];
    CFStringRef domain = (__bridge CFStringRef)kCCTrimDomain;
    CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value, domain);
    CFPreferencesAppSynchronize(domain);
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         (__bridge CFStringRef)kCCTrimReload,
                                         NULL, NULL, YES);
}

@end

@implementation CCTrimRootListController

// 首页沿用 PSListController 原生表格行为（与 sini 原版 CCBRootListController 一致）：
// 不重写 numberOfRows / cellForRow / didSelect / dataSource，plist 以 PSGroupCell
// 开头。1.0.9 自己接管整张表导致 Preferences 内部 estimatedHeight 行号映射越界闪退，
// 已回退为纯原生路线；行高由基类 heightForRow 按分段映射给出（不会越界）。
- (void)viewDidLoad {
    [super viewDidLoad];
    CCTrimPrefsTrace(@"root viewDidLoad begin");
    self.title = @"CCTrim";
    UITableView *tableView = CCTrimTableViewForController(self);
    if (tableView) {
        tableView.backgroundColor = CCTrimCanvasColor();
        tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
        tableView.showsVerticalScrollIndicator = NO;
    } else {
        CCTrimPrefsTrace(@"root tableView unavailable in viewDidLoad");
    }

    @try {
        CGFloat width = tableView.bounds.size.width;
        if (width <= 0) width = UIScreen.mainScreen.bounds.size.width;
        CCTrimHeroView *hero = [[CCTrimHeroView alloc] initWithFrame:CGRectMake(0, 0, width, 220)];
        hero.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        tableView.tableHeaderView = hero;
    } @catch (NSException *e) {
        CCTrimPrefsTrace(@"root hero failed: %@ %@", e.name, e.reason);
    }

    if (@available(iOS 14.0, *)) {
        UIBarButtonItem *item = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"ellipsis.circle"]
                                                                style:UIBarButtonItemStylePlain
                                                               target:self
                                                               action:@selector(_cctrimShowMenu)];
        self.navigationItem.rightBarButtonItem = item;
    } else {
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"更多"
                                                                                 style:UIBarButtonItemStylePlain
                                                                                target:self
                                                                                action:@selector(_cctrimShowMenu)];
    }
    CCTrimPrefsTrace(@"root viewDidLoad end");
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    // Refresh the "开启 / 关闭" badges after returning from a detail page.
    if (self.isViewLoaded) [CCTrimTableViewForController(self) reloadData];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    PSSpecifier *specifier = CCTrimSpecifierForIndexPath(self, tableView, indexPath);
    BOOL reserved = [[specifier propertyForKey:@"reserved"] boolValue];
    if (!reserved) {
        [super tableView:tableView didSelectRowAtIndexPath:indexPath];
    }
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
}

- (void)_cctrimShowMenu {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"CCTrim"
                                                                   message:@"版本 1.0.12 · 配置管理"
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    sheet.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItem;
    __weak typeof(self) weakSelf = self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"导出配置" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        (void)a; [weakSelf exportPreferences];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"导入配置" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        (void)a; [weakSelf importPreferencesFromFile];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"重置设置" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        (void)a; [weakSelf confirmResetPreferences];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"诊断日志文件夹" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        (void)a; CCTrimOpenDiagFolderFrom(weakSelf);
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"关闭菜单" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)respring {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR("com.cctrim.prefs.respring"), NULL, NULL, YES);
}

- (void)confirmRespring {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"您现在要注销吗？"
                                                                   message:@"您需要注销以应用设置！"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        (void)a; [self respring];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)exportPreferences {
    NSURL *source = [NSURL fileURLWithPath:@"/var/mobile/Library/Preferences/com.cctrim.prefs.plist"];
    UIActivityViewController *activity = [[UIActivityViewController alloc] initWithActivityItems:@[source]
                                                                            applicationActivities:nil];
    activity.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItem;
    [self presentViewController:activity animated:YES completion:nil];
}

- (void)importPreferencesFromFile {
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc]
        initForOpeningContentTypes:@[[UTType typeWithIdentifier:@"public.plist"] ?: [UTType typeWithIdentifier:@"public.data"]]
                            asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    (void)picker;
    NSURL *url = urls.firstObject;
    if (!url) return;
    NSError *error = nil;
    NSData *data = [NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:&error];
    if (!data || error) return;
    NSString *dest = @"/var/mobile/Library/Preferences/com.cctrim.prefs.plist";
    [data writeToFile:dest atomically:YES];
    [CCTrimToastView showInView:self.view title:@"配置已成功导入" subtitle:@"您需要注销以应用设置！" success:YES];
    [self afterImportPreferencesConfirmRespring];
}

- (void)afterImportPreferencesConfirmRespring {
    [self confirmRespring];
}

- (void)confirmResetPreferences {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"您确定要重置插件所有设置吗？"
                                                                   message:nil
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
        (void)a; [self resetPreferences];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)resetPreferences {
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:kCCTrimDomain];
    NSDictionary *bundleDefaults = [NSDictionary dictionaryWithContentsOfFile:
        [[NSBundle bundleForClass:self.class] pathForResource:@"CCTrimDefaultValues" ofType:@"plist"]] ?: @{};
    CFStringRef domain = (__bridge CFStringRef)kCCTrimDomain;
    for (NSString *key in [defaults dictionaryRepresentation].allKeys) {
        [defaults removeObjectForKey:key];
        CFPreferencesSetAppValue((__bridge CFStringRef)key, NULL, domain);
    }
    for (NSString *key in bundleDefaults) {
        [defaults setObject:bundleDefaults[key] forKey:key];
        CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)bundleDefaults[key], domain);
    }
    [defaults synchronize];
    CFPreferencesAppSynchronize(domain);
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         (__bridge CFStringRef)kCCTrimReload, NULL, NULL, YES);
    [CCTrimToastView showInView:self.view title:@"已重置所有设置" subtitle:@"您需要注销以应用设置！" success:YES];
    [self afterResetPreferencesConfirmRespring];
}

- (void)afterResetPreferencesConfirmRespring {
    [self confirmRespring];
}

@end

@implementation CCTrimTuneListController
@end

@implementation CCTrimReservedListController
@end

@implementation CCTrimBorderListController
@end

@implementation CCTrimRadiusListController
@end

@implementation CCTrimModulesListController
@end

@implementation CCTrimSystemListController
- (void)respring {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR("com.cctrim.prefs.respring"), NULL, NULL, YES);
}

- (void)openDiagFolder {
    CCTrimOpenDiagFolderFrom(self);
}

- (void)showDiagnostics {
    NSArray<NSString *> *files = CCTrimDiagLogFiles();
    if (files.count == 0) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"暂无诊断数据"
            message:@"请先注销一次 SpringBoard，打开控制中心拖动亮度 / 音量滑块或播放器，然后再回来查看。\n\n日志目录：\n/var/mobile/Library/CCTrim/diag"
            preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    NSMutableString *out = [NSMutableString string];
    for (NSString *path in files) {
        NSString *txt = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
        [out appendFormat:@"════════ %@ ════════\n%@\n\n", path, txt ?: @"(读取失败)"];
    }
    CCTrimDiagViewController *vc = [[CCTrimDiagViewController alloc] init];
    vc.reportText = out;
    vc.reportFiles = files;
    [self.navigationController pushViewController:vc animated:YES];
}
@end

@implementation CCTrimRadiusBorderListController
@end

@implementation CCTrimSlidersSettingsListController
@end

@implementation CCTrimPercentageListController
@end

@implementation CCTrimModuleSupportListController
- (void)openReadme {
    CCTrimReadmeViewController *vc = [[CCTrimReadmeViewController alloc] init];
    [self.navigationController pushViewController:vc animated:YES];
}
- (void)ccthemePath {
    NSURL *url = [NSURL URLWithString:@"filza:///var/mobile/Library/CCTrim.bundle/"];
    if ([[UIApplication sharedApplication] canOpenURL:url]) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }
}
@end

@implementation CCTrimMediaLayoutListController
- (void)bgimage {
    NSURL *url = [NSURL URLWithString:@"filza:///var/mobile/Library/CCTrim/"];
    if ([[UIApplication sharedApplication] canOpenURL:url]) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }
}
@end

@implementation CCTrimLayoutSupportListController
@end

@implementation CCTrimConnectivityModuleColorListController
@end

@implementation CCTrimConnectivityModuleOrderListController

- (instancetype)init {
    self = [super init];
    if (self) {
        _prefs = [[NSUserDefaults alloc] initWithSuiteName:kCCTrimDomain];
        NSArray *saved = [_prefs arrayForKey:@"buttonOrder"];
        _order = saved.count == 6 ? saved :
            @[@"airplaneButton", @"cellularDataButton", @"wifiButton", @"bluetoothButton", @"airDropButton", @"hotspotButton"];
    }
    return self;
}

- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *specs = [NSMutableArray array];
        NSDictionary *displayNames = @{
            @"airplaneButton": @"飞行模式的按钮", @"cellularDataButton": @"蜂窝网络的按钮",
            @"wifiButton": @"无线局域网按钮", @"bluetoothButton": @"蓝牙链接的按钮",
            @"airDropButton": @"隔空投送的按钮", @"hotspotButton": @"个人热点的按钮"
        };
        for (NSString *bid in self.order) {
            PSSpecifier *s = [PSSpecifier preferenceSpecifierNamed:displayNames[bid] ?: bid
                                                            target:self
                                                               set:NULL
                                                               get:NULL
                                                            detail:nil
                                                              cell:PSStaticTextCell
                                                              edit:nil];
            [s setProperty:bid forKey:@"buttonID"];
            [s setProperty:@YES forKey:@"editable"];
            [specs addObject:s];
        }
        PSSpecifier *footer = [PSSpecifier preferenceSpecifierNamed:@"按住右侧按钮后拖动以设置排列顺序"
                                                             target:self set:NULL get:NULL
                                                            detail:nil
                                                              cell:PSGroupCell edit:nil];
        [specs addObject:footer];
        _specifiers = specs;
    }
    return _specifiers;
}

- (BOOL)tableView:(UITableView *)tableView canMoveRowAtIndexPath:(NSIndexPath *)indexPath {
    (void)tableView; (void)indexPath;
    return YES;
}

- (UITableViewCellEditingStyle)tableView:(UITableView *)tableView editingStyleForRowAtIndexPath:(NSIndexPath *)indexPath {
    (void)tableView; (void)indexPath;
    return UITableViewCellEditingStyleNone;
}

- (void)tableView:(UITableView *)tableView moveRowAtIndexPath:(NSIndexPath *)source toIndexPath:(NSIndexPath *)dest {
    NSMutableArray *mutable = [self.order mutableCopy];
    NSString *item = mutable[source.row];
    [mutable removeObjectAtIndex:source.row];
    [mutable insertObject:item atIndex:dest.row];
    self.order = mutable;
    [self.prefs setObject:mutable forKey:@"buttonOrder"];
    [self.prefs synchronize];
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         (__bridge CFStringRef)kCCTrimReload, NULL, NULL, YES);
    _specifiers = nil;
    [self reloadSpecifiers];
}

@end

@implementation CCTrimOtherListController
@end

@implementation CCTrimBackgroundListController
- (void)bgimage {
    NSURL *url = [NSURL URLWithString:@"filza:///var/mobile/Library/CCTrim/"];
    if ([[UIApplication sharedApplication] canOpenURL:url]) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }
}
- (void)openBackgroundFolder {
    [self bgimage];
}
@end
