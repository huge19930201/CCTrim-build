#import "CCTrimCells.h"
#import "CCTrimPrefsDiag.h"
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/runtime.h>
#import <math.h>

static NSString *const kCCTrimDomain = @"com.cctrim.prefs";
static NSString *const kCCTrimReload = @"com.cctrim.prefs.reload";

static NSString *CCTrimImagePath(NSString *key) {
    NSString *dir = @"/var/mobile/Library/CCTrim";
    [[NSFileManager defaultManager] createDirectoryAtPath:dir
                                withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *name = [key isEqualToString:@"BackgroundImageDark"] ? @"BackgroundImageDark" : @"BackgroundImageLight";
    return [dir stringByAppendingPathComponent:name];
}

static UIColor *CCTrimColorFromHex(NSString *hexString) {
    if (![hexString isKindOfClass:[NSString class]] || hexString.length == 0) return [UIColor whiteColor];
    NSString *hex = hexString;
    CGFloat alpha = 1.0;
    NSArray *parts = [hex componentsSeparatedByString:@":"];
    if (parts.count == 2) { hex = parts[0]; alpha = MIN(MAX([parts[1] doubleValue] / 100.0, 0), 1); }
    if ([hex hasPrefix:@"#"]) hex = [hex substringFromIndex:1];
    if (hex.length != 6) return [UIColor whiteColor];
    unsigned int rgb = 0;
    [[NSScanner scannerWithString:hex] scanHexInt:&rgb];
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF)/255.0
                           green:((rgb >> 8) & 0xFF)/255.0
                            blue:(rgb & 0xFF)/255.0
                           alpha:alpha];
}

static NSString *CCTrimHexFromColor(UIColor *color, BOOL withAlpha) {
    CGFloat r = 0, g = 0, b = 0, a = 1;
    [color getRed:&r green:&g blue:&b alpha:&a];
    NSString *hex = [NSString stringWithFormat:@"#%02X%02X%02X", (int)(r*255), (int)(g*255), (int)(b*255)];
    return withAlpha ? [NSString stringWithFormat:@"%@:%.0f", hex, a*100] : hex;
}

static void CCTrimWriteValue(NSString *key, id value) {
    if (key.length == 0) return;
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:kCCTrimDomain];
    [defaults setObject:value forKey:key];
    [defaults synchronize];
    CFStringRef domain = (__bridge CFStringRef)kCCTrimDomain;
    CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value, domain);
    CFPreferencesAppSynchronize(domain);
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         (__bridge CFStringRef)kCCTrimReload, NULL, NULL, YES);
}

static void CCTrimApplySubtitle(PSTableCell *cell, PSSpecifier *spec) {
    NSString *info = [spec propertyForKey:@"infoMessage"];
    if ([info isKindOfClass:[NSString class]]) cell.detailTextLabel.text = info;
    cell.detailTextLabel.numberOfLines = 2;
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
}

#pragma mark - Subtitle cells

@implementation CCTrimSwitchSubtitleCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid specifier:(PSSpecifier *)spec {
    self = [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:rid specifier:spec];
    if (self) CCTrimApplySubtitle(self, spec);
    return self;
}
@end

@implementation CCTrimLinkListSubtitleCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid specifier:(PSSpecifier *)spec {
    self = [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:rid specifier:spec];
    if (self) CCTrimApplySubtitle(self, spec);
    return self;
}
- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)spec {
    [super refreshCellContentsWithSpecifier:spec];
    CCTrimApplySubtitle(self, spec);
    self.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
}
@end

@implementation CCTrimSegmentControlCell
- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)spec {
    [super refreshCellContentsWithSpecifier:spec];
    self.tintColor = [UIColor systemBlueColor];
}
@end

@implementation CCTrimSegmentSeparatorControlCell
- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)spec {
    [super refreshCellContentsWithSpecifier:spec];
    self.tintColor = [UIColor systemBlueColor];
}
@end

// iOS 16.3 的私有 PSSliderTableCell 会反复重排 / 隐藏 contentView 与原生标签，
// 在其上打补丁始终会出现整行空白。这里改为基于普通 PSTableCell 的完整自绘实现：
// 标题、右侧数值、滑杆、功能说明以及偏好读写全部由本类自行管理，不依赖任何私有控件。
static NSString *CCTrimFormatSliderValue(double value, double minVal, double maxVal) {
    double span = fabs(maxVal - minVal);
    if (span <= 2.0) return [NSString stringWithFormat:@"%.2f", value];
    if (fabs(value - round(value)) < 0.0001) return [NSString stringWithFormat:@"%.0f", value];
    return [NSString stringWithFormat:@"%.1f", value];
}

@interface CCTrimSliderCell () {
    UILabel *_cctrimTitleLabel;
    UILabel *_cctrimValueLabel;
    UILabel *_cctrimHintLabel;
    UISlider *_cctrimSlider;
    double _cctrimMin;
    double _cctrimMax;
}
- (void)cctrimSliderValueChanged:(UISlider *)slider;
@end

@implementation CCTrimSliderCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid specifier:(PSSpecifier *)spec {
    self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:rid specifier:spec];
    if (self) {
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.clipsToBounds = YES;
        [self cctrimBuildViews];
    }
    return self;
}

- (void)cctrimBuildViews {
    if (!_cctrimTitleLabel) {
        _cctrimTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _cctrimTitleLabel.font = [UIFont systemFontOfSize:14.5 weight:UIFontWeightSemibold];
        _cctrimTitleLabel.textColor = [UIColor labelColor];
        _cctrimTitleLabel.numberOfLines = 1;
        _cctrimTitleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _cctrimTitleLabel.adjustsFontSizeToFitWidth = YES;
        _cctrimTitleLabel.minimumScaleFactor = 0.7;
        _cctrimTitleLabel.backgroundColor = [UIColor clearColor];
        [self.contentView addSubview:_cctrimTitleLabel];
    }
    if (!_cctrimValueLabel) {
        _cctrimValueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _cctrimValueLabel.font = [UIFont monospacedDigitSystemFontOfSize:13 weight:UIFontWeightMedium];
        _cctrimValueLabel.textColor = [UIColor secondaryLabelColor];
        _cctrimValueLabel.textAlignment = NSTextAlignmentRight;
        _cctrimValueLabel.adjustsFontSizeToFitWidth = YES;
        _cctrimValueLabel.minimumScaleFactor = 0.7;
        _cctrimValueLabel.backgroundColor = [UIColor clearColor];
        [self.contentView addSubview:_cctrimValueLabel];
    }
    if (!_cctrimSlider) {
        _cctrimSlider = [[UISlider alloc] initWithFrame:CGRectZero];
        _cctrimSlider.continuous = YES;
        _cctrimSlider.backgroundColor = [UIColor clearColor];
        [_cctrimSlider addTarget:self action:@selector(cctrimSliderValueChanged:)
                forControlEvents:UIControlEventValueChanged];
        [self.contentView addSubview:_cctrimSlider];
    }
    if (!_cctrimHintLabel) {
        _cctrimHintLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _cctrimHintLabel.font = [UIFont systemFontOfSize:11];
        _cctrimHintLabel.textColor = [UIColor secondaryLabelColor];
        _cctrimHintLabel.numberOfLines = 1;
        _cctrimHintLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _cctrimHintLabel.backgroundColor = [UIColor clearColor];
        [self.contentView addSubview:_cctrimHintLabel];
    }
    self.contentView.hidden = NO;
    self.contentView.alpha = 1.0;
    self.contentView.clipsToBounds = NO;
    _cctrimTitleLabel.hidden = NO;
    _cctrimValueLabel.hidden = NO;
    _cctrimSlider.hidden = NO;
    _cctrimHintLabel.hidden = NO;
    // PSTableCell 自带的 textLabel / detailTextLabel / imageView 一律隐藏，避免与自绘内容重叠。
    self.textLabel.hidden = YES;
    self.textLabel.text = nil;
    self.detailTextLabel.hidden = YES;
    self.detailTextLabel.text = nil;
    if (self.imageView) self.imageView.hidden = YES;
}

- (double)cctrimCurrentValueForSpecifier:(PSSpecifier *)spec {
    NSString *key = [spec propertyForKey:@"key"];
    id raw = nil;
    if (key.length) {
        NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:kCCTrimDomain];
        raw = [defaults objectForKey:key];
        if (raw == nil) {
            raw = CFBridgingRelease(CFPreferencesCopyAppValue((__bridge CFStringRef)key,
                                                             (__bridge CFStringRef)kCCTrimDomain));
        }
    }
    id fallback = [spec propertyForKey:@"default"];
    if (raw == nil) raw = fallback;
    double value = [raw respondsToSelector:@selector(doubleValue)] ? [raw doubleValue] : 0.0;
    return MIN(MAX(value, _cctrimMin), _cctrimMax);
}

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)spec {
    NSString *fallbackTitle = self.textLabel.text;
    [super refreshCellContentsWithSpecifier:spec];
    [self cctrimBuildViews];
    self.tintColor = [UIColor systemBlueColor];

    NSString *title = [spec propertyForKey:@"label"];
    if (![title isKindOfClass:[NSString class]] || !title.length) title = [spec propertyForKey:@"title"];
    if (![title isKindOfClass:[NSString class]] || !title.length) {
        @try {
            id n = [spec performSelector:@selector(name)];
            if ([n isKindOfClass:[NSString class]] && [n length]) title = n;
        } @catch (NSException *exception) { (void)exception; }
    }
    if (![title isKindOfClass:[NSString class]] || !title.length) title = fallbackTitle;
    _cctrimTitleLabel.text = title ?: @"";

    NSString *hint = [spec propertyForKey:@"infoMessage"];
    _cctrimHintLabel.text = ([hint isKindOfClass:[NSString class]] && hint.length) ? hint : @"";

    id minObj = [spec propertyForKey:@"min"];
    id maxObj = [spec propertyForKey:@"max"];
    _cctrimMin = [minObj respondsToSelector:@selector(doubleValue)] ? [minObj doubleValue] : 0.0;
    _cctrimMax = [maxObj respondsToSelector:@selector(doubleValue)] ? [maxObj doubleValue] : 1.0;
    if (_cctrimMax <= _cctrimMin) _cctrimMax = _cctrimMin + 1.0;

    _cctrimSlider.minimumValue = (float)_cctrimMin;
    _cctrimSlider.maximumValue = (float)_cctrimMax;
    double value = [self cctrimCurrentValueForSpecifier:spec];
    _cctrimSlider.value = (float)value;
    _cctrimValueLabel.text = CCTrimFormatSliderValue(value, _cctrimMin, _cctrimMax);
    CCTrimPrefsTrace(@"CCTrimSliderCell key=%@ title=%@ min=%.2f max=%.2f value=%.2f",
                     [spec propertyForKey:@"key"] ?: @"(nil)", _cctrimTitleLabel.text,
                     _cctrimMin, _cctrimMax, value);
    [self setNeedsLayout];
}

- (void)cctrimSliderValueChanged:(UISlider *)slider {
    double v = MIN(MAX((double)slider.value, _cctrimMin), _cctrimMax);
    _cctrimValueLabel.text = CCTrimFormatSliderValue(v, _cctrimMin, _cctrimMax);
    NSString *key = [self.specifier propertyForKey:@"key"];
    if (key.length == 0) return;
    CCTrimWriteValue(key, @(v));
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self cctrimBuildViews];
    // 防止行高偏小时子控件溢出到下一行的卡片背景上
    self.contentView.clipsToBounds = YES;

    CGRect cv = self.contentView.bounds;
    if (cv.size.width < 10.0 && self.bounds.size.width > 10.0) {
        self.contentView.frame = self.bounds;
        cv = self.contentView.bounds;
    }
    CGFloat side = 18.0;
    CGFloat top = 8.0;
    CGFloat innerW = MAX(0.0, cv.size.width - side * 2.0);
    CGFloat valueW = 52.0;
    CGFloat topH = 20.0;

    // 兜底：若系统仍按 44pt 给行高，至少让标题、数值、滑杆都落在行内，避免滑杆被遮挡
    if (cv.size.height < 84.0) {
        _cctrimTitleLabel.frame = CGRectMake(side, 4.0, MAX(0.0, innerW - valueW - 8.0), 18.0);
        _cctrimValueLabel.frame = CGRectMake(cv.size.width - side - valueW, 4.0, valueW, 18.0);
        _cctrimSlider.frame = CGRectMake(side, 24.0, innerW, MAX(0.0, cv.size.height - 28.0));
        _cctrimHintLabel.hidden = YES;
        return;
    }

    _cctrimHintLabel.hidden = NO;
    _cctrimTitleLabel.frame = CGRectMake(side, top,
                                         MAX(0.0, innerW - valueW - 8.0), topH);
    _cctrimValueLabel.frame = CGRectMake(cv.size.width - side - valueW, top, valueW, topH);
    _cctrimSlider.frame = CGRectMake(side, 34.0, innerW, 30.0);
    _cctrimHintLabel.frame = CGRectMake(side, 68.0, innerW, 16.0);
}

@end

#pragma mark - Color picker cell (same trigger as the original: setSelected:animated:)

@interface CCTrimColorPickerCell () <UIColorPickerViewControllerDelegate>
@end

@implementation CCTrimColorPickerCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid specifier:(PSSpecifier *)spec {
    self = [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:rid specifier:spec];
    if (self) [self refreshCellContentsWithSpecifier:spec];
    return self;
}

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)spec {
    [super refreshCellContentsWithSpecifier:spec];
    NSString *key = [spec propertyForKey:@"key"];
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:kCCTrimDomain];
    NSString *hex = [defaults stringForKey:key] ?: [spec propertyForKey:@"fallbackHex"] ?: @"#FFFFFF:100";
    self.detailTextLabel.text = hex;
    self.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    self.detailTextLabel.font = [UIFont systemFontOfSize:12];
    UIView *swatch = [self viewWithTag:4212] ?: ({
        UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 22, 22)];
        v.tag = 4212;
        v.layer.cornerRadius = 5;
        v.layer.borderWidth = 0.5;
        v.layer.borderColor = [UIColor separatorColor].CGColor;
        v.userInteractionEnabled = NO;
        v;
    });
    if (!swatch.superview) self.accessoryView = swatch;
    ((UIView *)[self viewWithTag:4212]).backgroundColor = CCTrimColorFromHex(hex);
}

- (void)setSelected:(BOOL)selected animated:(BOOL)animated {
    [super setSelected:selected animated:animated];
    if (!selected) return;
    [self setSelected:NO animated:NO];
    [self performSelector:@selector(_cctrimPresentColorPicker) withObject:nil afterDelay:0.0];
}

- (void)_cctrimPresentColorPicker {
    PSSpecifier *spec = self.specifier;
    NSString *key = [spec propertyForKey:@"key"];
    if (key.length == 0) return;
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:kCCTrimDomain];
    NSString *hex = [defaults stringForKey:key] ?: [spec propertyForKey:@"fallbackHex"] ?: @"#FFFFFF:100";
    BOOL alpha = [[spec propertyForKey:@"supportsAlpha"] boolValue];
    UIColorPickerViewController *picker = [[UIColorPickerViewController alloc] init];
    picker.delegate = self;
    picker.selectedColor = CCTrimColorFromHex(hex);
    picker.supportsAlpha = alpha;
    objc_setAssociatedObject(picker, "cctrim_key", key, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(picker, "cctrim_alpha", @(alpha), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIResponder *next = self.nextResponder;
    while (next && ![next isKindOfClass:[UIViewController class]]) next = next.nextResponder;
    if ([next isKindOfClass:[UIViewController class]]) {
        [(UIViewController *)next presentViewController:picker animated:YES completion:nil];
    }
}

- (void)colorPickerViewControllerDidSelectColor:(UIColorPickerViewController *)controller {
    NSString *key = objc_getAssociatedObject(controller, "cctrim_key");
    BOOL alpha = [objc_getAssociatedObject(controller, "cctrim_alpha") boolValue];
    CCTrimWriteValue(key, CCTrimHexFromColor(controller.selectedColor, alpha));
    self.detailTextLabel.text = CCTrimHexFromColor(controller.selectedColor, alpha);
    ((UIView *)[self viewWithTag:4212]).backgroundColor = controller.selectedColor;
}

@end

#pragma mark - Button cell

@implementation CCTrimButtonCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid specifier:(PSSpecifier *)spec {
    self = [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:rid specifier:spec];
    if (self) CCTrimApplySubtitle(self, spec);
    return self;
}
- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)spec {
    [super refreshCellContentsWithSpecifier:spec];
    self.tintColor = [UIColor systemBlueColor];
}
@end

#pragma mark - Image picker cell

@interface CCTrimImagePickerCell () <PHPickerViewControllerDelegate, UIDocumentPickerDelegate, UIContextMenuInteractionDelegate>
@end

@implementation CCTrimImagePickerCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid specifier:(PSSpecifier *)spec {
    self = [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:rid specifier:spec];
    if (self) {
        NSString *key = [spec propertyForKey:@"key"] ?: @"BackgroundImageLight";
        UIImage *thumb = [UIImage imageWithContentsOfFile:CCTrimImagePath(key)];
        if (thumb) self.imageView.image = thumb;
        self.detailTextLabel.text = thumb ? @"已选择图片（点击更换）" : @"未选择";
        if (@available(iOS 14.0, *)) {
            [self addInteraction:[[UIContextMenuInteraction alloc] initWithDelegate:self]];
        }
    }
    return self;
}
- (UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)interaction
                       configurationForMenuAtLocation:(CGPoint)location {
    (void)interaction; (void)location;
    __weak typeof(self) weakSelf = self;
    UIAction *photo = [UIAction actionWithTitle:@"从相册中选择" image:[UIImage systemImageNamed:@"photo"]
                                     identifier:@"photo" handler:^(__kindof UIAction *a) { (void)a; [weakSelf _ccPresentPhotoPicker]; }];
    UIAction *files = [UIAction actionWithTitle:@"从文件中选择" image:[UIImage systemImageNamed:@"folder"]
                                     identifier:@"files" handler:^(__kindof UIAction *a) { (void)a; [weakSelf _ccPresentFilePicker]; }];
    UIAction *remove = [UIAction actionWithTitle:@"删除已选图片" image:[UIImage systemImageNamed:@"trash"]
                                      identifier:@"delete"
                                      handler:^(__kindof UIAction *a) { (void)a; [weakSelf _ccDeleteImage]; }];
    return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil
                                                    actionProvider:^UIMenu *(NSArray<UIMenuElement *> *suggested) {
        (void)suggested; return [UIMenu menuWithTitle:@"管理图片" children:@[photo, files, remove]];
    }];
}
- (void)_ccPresentPhotoPicker {
    PHPickerConfiguration *config = [[PHPickerConfiguration alloc] init];
    config.filter = [PHPickerFilter imagesFilter];
    config.selectionLimit = 1;
    PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:config];
    picker.delegate = self;
    UIViewController *host = [self _ccHost];
    if (host) [host presentViewController:picker animated:YES completion:nil];
}
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    PHPickerResult *result = results.firstObject;
    if (!result) return;
    [result.itemProvider loadObjectOfClass:[UIImage class] completionHandler:^(UIImage *image, NSError *error) {
        (void)error;
        if (image) dispatch_async(dispatch_get_main_queue(), ^{ [self _ccSaveImage:image]; });
    }];
}
- (void)_ccPresentFilePicker {
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc]
        initForOpeningContentTypes:@[[UTType typeWithIdentifier:@"public.image"]] asCopy:YES];
    picker.delegate = self;
    UIViewController *host = [self _ccHost];
    if (host) [host presentViewController:picker animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    (void)picker;
    NSURL *url = urls.firstObject;
    UIImage *image = url ? [UIImage imageWithContentsOfFile:url.path] : nil;
    if (image) [self _ccSaveImage:image];
}
- (void)_ccSaveImage:(UIImage *)image {
    NSString *key = [self.specifier propertyForKey:@"key"] ?: @"BackgroundImageLight";
    [UIImagePNGRepresentation(image) writeToFile:CCTrimImagePath(key) atomically:YES];
    self.imageView.image = image;
    self.detailTextLabel.text = @"已选择图片（点击更换）";
    [CCTrimToastView showInView:self.window title:@"选择成功" subtitle:@"已保存图片" success:YES];
}
- (void)_ccDeleteImage {
    NSString *key = [self.specifier propertyForKey:@"key"] ?: @"BackgroundImageLight";
    [[NSFileManager defaultManager] removeItemAtPath:CCTrimImagePath(key) error:nil];
    self.imageView.image = nil;
    self.detailTextLabel.text = @"未选择";
}
- (UIViewController *)_ccHost {
    id next = self.nextResponder;
    while (next) {
        if ([next isKindOfClass:[UIViewController class]]) return next;
        next = [next nextResponder];
    }
    return nil;
}
@end

#pragma mark - Developer cell

@implementation CCTrimDeveloperCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid specifier:(PSSpecifier *)spec {
    self = [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:rid specifier:spec];
    if (self) {
        self.textLabel.text = [spec propertyForKey:@"title"];
        self.detailTextLabel.text = [spec propertyForKey:@"subtitle"];
        self.detailTextLabel.numberOfLines = 0;
        NSString *imageName = [spec propertyForKey:@"image"];
        if ([imageName isKindOfClass:[NSString class]]) {
            self.imageView.image = [UIImage systemImageNamed:imageName];
        }
    }
    return self;
}
@end

#pragma mark - Toast

@implementation CCTrimToastView

+ (void)showInView:(UIView *)view title:(NSString *)title subtitle:(NSString *)subtitle success:(BOOL)success {
    if (!view) return;
    CCTrimToastView *toast = [[self alloc] initWithTitle:title subtitle:subtitle success:success];
    [view addSubview:toast];
    toast.frame = CGRectMake(20, CGRectGetHeight(view.bounds) - 120, CGRectGetWidth(view.bounds) - 40, 80);
    toast.alpha = 0;
    toast.transform = CGAffineTransformMakeTranslation(0, 20);
    [UIView animateWithDuration:0.3 animations:^{
        toast.alpha = 1;
        toast.transform = CGAffineTransformIdentity;
    } completion:^(BOOL finished) {
        (void)finished;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [UIView animateWithDuration:0.3 animations:^{ toast.alpha = 0; } completion:^(BOOL f) {
                (void)f; [toast removeFromSuperview];
            }];
        });
    }];
}

- (instancetype)initWithTitle:(NSString *)title subtitle:(NSString *)subtitle success:(BOOL)success {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        self.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.82];
        self.layer.cornerRadius = 14;
        self.clipsToBounds = YES;
        UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:success ? @"checkmark.circle.fill" : @"xmark.circle.fill"]];
        icon.tintColor = success ? [UIColor systemGreenColor] : [UIColor systemRedColor];
        icon.frame = CGRectMake(16, 24, 30, 30);
        [self addSubview:icon];
        UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(56, 12, 240, 22)];
        titleLabel.text = title;
        titleLabel.textColor = [UIColor whiteColor];
        titleLabel.font = [UIFont boldSystemFontOfSize:15];
        [self addSubview:titleLabel];
        UILabel *subLabel = [[UILabel alloc] initWithFrame:CGRectMake(56, 38, 240, 30)];
        subLabel.text = subtitle;
        subLabel.textColor = [UIColor lightGrayColor];
        subLabel.font = [UIFont systemFontOfSize:12];
        subLabel.numberOfLines = 2;
        [self addSubview:subLabel];
    }
    return self;
}

@end
