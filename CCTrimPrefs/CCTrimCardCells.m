#import "CCTrimCardCells.h"
#import "CCTrimPrefsDiag.h"
#import <QuartzCore/QuartzCore.h>
#import <CoreFoundation/CoreFoundation.h>

UIColor *CCTrimAccentColor(void) {
    return [UIColor colorWithRed:0x66 / 255.0 green:0x77 / 255.0 blue:0xE8 / 255.0 alpha:1.0];
}

UIColor *CCTrimAccentSoftColor(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        if (tc.userInterfaceStyle == UIUserInterfaceStyleDark)
            return [UIColor colorWithRed:0.17 green:0.19 blue:0.33 alpha:1.0];
        return [UIColor colorWithRed:0xEE / 255.0 green:0xF0 / 255.0 blue:0xFF / 255.0 alpha:1.0];
    }];
}

UIColor *CCTrimCardColor(void) {
    return [UIColor secondarySystemGroupedBackgroundColor];
}

UIColor *CCTrimCanvasColor(void) {
    return [UIColor systemGroupedBackgroundColor];
}

UIColor *CCTrimMutedColor(void) {
    return [UIColor secondaryLabelColor];
}

UIColor *CCTrimInkColor(void) {
    return [UIColor labelColor];
}

// Inset-grouped table views already indent cells horizontally; plain grouped ones do not.
// Return the extra side margin a card should use so the visual gutter stays ~12pt either way.
static CGFloat CCTrimSideMargin(CGFloat cellWidth) {
    CGFloat screenW = UIScreen.mainScreen.bounds.size.width;
    if (cellWidth > 0 && (screenW - cellWidth) > 8.0) return 0.0;
    return 12.0;
}

static UIColor *CCTrimBadgeGreenBG(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return tc.userInterfaceStyle == UIUserInterfaceStyleDark
            ? [UIColor colorWithRed:0.10 green:0.28 blue:0.21 alpha:1.0]
            : [UIColor colorWithRed:0xE8 / 255.0 green:0xF7 / 255.0 blue:0xF0 / 255.0 alpha:1.0];
    }];
}

static UIColor *CCTrimBadgeGreenText(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return tc.userInterfaceStyle == UIUserInterfaceStyleDark
            ? [UIColor colorWithRed:0.52 green:0.90 blue:0.72 alpha:1.0]
            : [UIColor colorWithRed:0.18 green:0.66 blue:0.46 alpha:1.0];
    }];
}

static UIColor *CCTrimBadgeGrayBG(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return tc.userInterfaceStyle == UIUserInterfaceStyleDark
            ? [UIColor colorWithWhite:1.0 alpha:0.10]
            : [UIColor colorWithRed:0xF0 / 255.0 green:0xF2 / 255.0 blue:0xF6 / 255.0 alpha:1.0];
    }];
}

static UILabel *CCTrimMakePill(NSString *text, UIFont *font, UIColor *textColor, UIColor *bgColor, UIColor *borderColor) {
    UILabel *l = [[UILabel alloc] init];
    l.text = text;
    l.font = font;
    l.textColor = textColor;
    l.textAlignment = NSTextAlignmentCenter;
    l.backgroundColor = bgColor;
    l.layer.cornerRadius = 11;
    l.layer.cornerCurve = kCACornerCurveContinuous;
    l.layer.masksToBounds = YES;
    if (borderColor) {
        l.layer.borderWidth = 1.0 / [UIScreen mainScreen].scale;
        l.layer.borderColor = borderColor.CGColor;
    }
    return l;
}

#pragma mark - Row card background (detail pages)

@interface CCTrimRowBGView : UIView {
    UIView *_card;
    UIView *_line;
}
@property (nonatomic, assign) BOOL highlightedStyle;
@property (nonatomic, assign) BOOL showsLine;
@end

@implementation CCTrimRowBGView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.clipsToBounds = NO;
        _card = [[UIView alloc] initWithFrame:CGRectZero];
        _card.layer.cornerRadius = 14;
        _card.layer.cornerCurve = kCACornerCurveContinuous;
        _card.layer.masksToBounds = YES;
        [self addSubview:_card];
        _line = [[UIView alloc] initWithFrame:CGRectZero];
        [_card addSubview:_line];
        _showsLine = YES;
        [self applyColors];
    }
    return self;
}

- (void)setHighlightedStyle:(BOOL)highlightedStyle {
    _highlightedStyle = highlightedStyle;
    [self applyColors];
}

- (void)setShowsLine:(BOOL)showsLine {
    _showsLine = showsLine;
    _line.hidden = !showsLine;
}

- (void)applyColors {
    _card.backgroundColor = _highlightedStyle ? CCTrimAccentSoftColor() : CCTrimCardColor();
    _line.backgroundColor = [UIColor separatorColor];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    [self applyColors];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    CGFloat m = CCTrimSideMargin(w);
    _card.frame = CGRectMake(m, 2.5, w - m * 2.0, h - 5);
    _line.frame = CGRectMake(16, _card.bounds.size.height - 0.5, _card.bounds.size.width - 32, 0.5);
}

@end

void CCTrimInstallCardBackground(UITableViewCell *cell, BOOL first, BOOL last) {
    (void)first; (void)last;
    // Detail rows are rendered as independent rounded pills (5pt gutter), so no
    // inner divider is needed.
    CCTrimRowBGView *bg = [[CCTrimRowBGView alloc] initWithFrame:cell.bounds];
    bg.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    bg.showsLine = NO;
    cell.backgroundView = bg;
    CCTrimRowBGView *sel = [[CCTrimRowBGView alloc] initWithFrame:cell.bounds];
    sel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    sel.highlightedStyle = YES;
    sel.showsLine = NO;
    cell.selectedBackgroundView = sel;
    cell.backgroundColor = [UIColor clearColor];
}

#pragma mark - Hero banner

@interface CCTrimHeroView () {
    UIView *_card;
    CAGradientLayer *_gradient;
    UIView *_bubble1;
    UIView *_bubble2;
    UILabel *_eyebrow;
    UILabel *_title;
    UILabel *_subtitle;
    UILabel *_status;
    NSArray<UILabel *> *_tags;
}
@end

@implementation CCTrimHeroView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        _card = [[UIView alloc] initWithFrame:CGRectZero];
        _card.layer.cornerRadius = 24;
        _card.layer.cornerCurve = kCACornerCurveContinuous;
        _card.layer.masksToBounds = YES;
        [self addSubview:_card];

        _gradient = [CAGradientLayer layer];
        _gradient.colors = @[
            (__bridge id)[UIColor colorWithRed:0x1D / 255.0 green:0x25 / 255.0 blue:0x40 / 255.0 alpha:1.0].CGColor,
            (__bridge id)[UIColor colorWithRed:0x3D / 255.0 green:0x4A / 255.0 blue:0x94 / 255.0 alpha:1.0].CGColor,
            (__bridge id)[UIColor colorWithRed:0x66 / 255.0 green:0x77 / 255.0 blue:0xE8 / 255.0 alpha:1.0].CGColor
        ];
        _gradient.startPoint = CGPointMake(0, 0);
        _gradient.endPoint = CGPointMake(1, 1);
        [_card.layer addSublayer:_gradient];

        _bubble1 = [[UIView alloc] initWithFrame:CGRectZero];
        _bubble1.backgroundColor = [UIColor colorWithRed:180 / 255.0 green:193 / 255.0 blue:1.0 alpha:0.15];
        _bubble1.layer.cornerRadius = 145;
        _bubble1.userInteractionEnabled = NO;
        [_card addSubview:_bubble1];

        _bubble2 = [[UIView alloc] initWithFrame:CGRectZero];
        _bubble2.backgroundColor = [UIColor colorWithRed:155 / 255.0 green:168 / 255.0 blue:1.0 alpha:0.12];
        _bubble2.layer.cornerRadius = 200;
        _bubble2.userInteractionEnabled = NO;
        [_card addSubview:_bubble2];

        _eyebrow = [[UILabel alloc] initWithFrame:CGRectZero];
        _eyebrow.text = @"CONTROL CENTER CUSTOMIZER";
        _eyebrow.font = [UIFont systemFontOfSize:10 weight:UIFontWeightHeavy];
        _eyebrow.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.72];
        [_card addSubview:_eyebrow];

        _title = [[UILabel alloc] initWithFrame:CGRectZero];
        _title.numberOfLines = 2;
        _title.font = [UIFont systemFontOfSize:27 weight:UIFontWeightHeavy];
        _title.textColor = [UIColor whiteColor];
        NSMutableAttributedString *ts = [[NSMutableAttributedString alloc] initWithString:@"让控制中心\n更像你的风格"
            attributes:@{NSFontAttributeName : _title.font, NSForegroundColorAttributeName : [UIColor whiteColor]}];
        NSMutableParagraphStyle *ps = [[NSMutableParagraphStyle alloc] init];
        ps.lineSpacing = 1;
        ps.maximumLineHeight = 31;
        [ts addAttribute:NSParagraphStyleAttributeName value:ps range:NSMakeRange(0, ts.length)];
        _title.attributedText = ts;
        [_card addSubview:_title];

        _subtitle = [[UILabel alloc] initWithFrame:CGRectZero];
        _subtitle.numberOfLines = 2;
        _subtitle.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
        _subtitle.textColor = [UIColor colorWithRed:0xD9 / 255.0 green:0xDF / 255.0 blue:0xFF / 255.0 alpha:1.0];
        _subtitle.text = @"全部功能收在「控制中心调校」一张卡片里，点条目进入二级页调节细节，后续新功能直接往里扩充。";
        [_card addSubview:_subtitle];

        _status = CCTrimMakePill(@"插件已启用",
            [UIFont systemFontOfSize:10.5 weight:UIFontWeightBold],
            [UIColor colorWithRed:0xC9 / 255.0 green:0xFF / 255.0 blue:0xE4 / 255.0 alpha:1.0],
            [UIColor colorWithRed:90 / 255.0 green:220 / 255.0 blue:160 / 255.0 alpha:0.18],
            [UIColor colorWithRed:120 / 255.0 green:240 / 255.0 blue:180 / 255.0 alpha:0.35]);
        [_card addSubview:_status];

        NSArray<NSString *> *tagTexts = @[@"✓ 图标着色已移除", @"✓ 数值实时跟随", @"✓ 开源模块可开关"];
        NSMutableArray *tags = [NSMutableArray array];
        for (NSString *t in tagTexts) {
            UILabel *tag = CCTrimMakePill(t,
                [UIFont systemFontOfSize:10.5 weight:UIFontWeightSemibold],
                [UIColor colorWithRed:0xEE / 255.0 green:0xF1 / 255.0 blue:0xFF / 255.0 alpha:1.0],
                [[UIColor whiteColor] colorWithAlphaComponent:0.10],
                [[UIColor whiteColor] colorWithAlphaComponent:0.24]);
            [_card addSubview:tag];
            [tags addObject:tag];
        }
        _tags = tags;
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    CGRect cardFrame = CGRectMake(12, 6, w - 24, h - 16);
    _card.frame = cardFrame;
    _gradient.frame = _card.bounds;
    CGFloat cw = _card.bounds.size.width, ch = _card.bounds.size.height;
    _bubble1.frame = CGRectMake(cw - 190, -110, 290, 290);
    _bubble2.frame = CGRectMake(cw - 290, ch - 170, 400, 400);

    _eyebrow.frame = CGRectMake(24, 24, cw - 140, 14);
    _title.frame = CGRectMake(24, 42, cw - 48, 68);
    _subtitle.frame = CGRectMake(24, 116, cw - 130, 36);
    _status.frame = CGRectMake(cw - 24 - 78, 22, 78, 22);

    CGFloat x = 24, y = 160;
    for (UILabel *tag in _tags) {
        CGSize sz = [tag sizeThatFits:CGSizeMake(CGFLOAT_MAX, 22)];
        CGFloat tw = ceil(sz.width) + 18;
        tag.frame = CGRectMake(x, y, tw, 22);
        x += tw + 6;
    }
}

@end

#pragma mark - Card header cell

@interface CCTrimCardHeaderCell () {
    UIView *_card;
    UIView *_mark;
    CAGradientLayer *_markGradient;
    UIImageView *_markIcon;
    UILabel *_title;
    UILabel *_subtitle;
    UILabel *_count;
}
@end

@implementation CCTrimCardHeaderCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier specifier:(PSSpecifier *)specifier {
    self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier specifier:specifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.clipsToBounds = NO;

        _card = [[UIView alloc] initWithFrame:CGRectZero];
        _card.backgroundColor = CCTrimCardColor();
        _card.layer.cornerRadius = 16;
        _card.layer.cornerCurve = kCACornerCurveContinuous;
        _card.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
        _card.layer.masksToBounds = YES;
        [self.contentView addSubview:_card];

        _mark = [[UIView alloc] initWithFrame:CGRectZero];
        _mark.layer.cornerRadius = 11;
        _mark.layer.cornerCurve = kCACornerCurveContinuous;
        _mark.layer.masksToBounds = YES;
        [_card addSubview:_mark];
        _markGradient = [CAGradientLayer layer];
        _markGradient.colors = @[
            (__bridge id)[UIColor colorWithRed:0x66 / 255.0 green:0x77 / 255.0 blue:0xE8 / 255.0 alpha:1.0].CGColor,
            (__bridge id)[UIColor colorWithRed:0x9B / 255.0 green:0xA8 / 255.0 blue:0xFF / 255.0 alpha:1.0].CGColor
        ];
        _markGradient.startPoint = CGPointMake(0, 0);
        _markGradient.endPoint = CGPointMake(1, 1);
        [_mark.layer addSublayer:_markGradient];

        _markIcon = [[UIImageView alloc] initWithFrame:CGRectZero];
        _markIcon.tintColor = [UIColor whiteColor];
        _markIcon.contentMode = UIViewContentModeScaleAspectFit;
        _markIcon.image = [UIImage systemImageNamed:@"slider.horizontal.3"];
        [_mark addSubview:_markIcon];

        _title = [[UILabel alloc] initWithFrame:CGRectZero];
        _title.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
        _title.textColor = CCTrimInkColor();
        _title.text = @"控制中心调校";
        [_card addSubview:_title];

        _subtitle = [[UILabel alloc] initWithFrame:CGRectZero];
        _subtitle.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
        _subtitle.textColor = CCTrimMutedColor();
        _subtitle.text = @"外观 · 数值 · 模块 · 持续扩充";
        [_card addSubview:_subtitle];

        _count = CCTrimMakePill(@"6 项", [UIFont systemFontOfSize:10 weight:UIFontWeightHeavy],
                                CCTrimAccentColor(), CCTrimAccentSoftColor(), nil);
        [_card addSubview:_count];
    }
    return self;
}

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier {
    if (!specifier) return;
    CCTrimPrefsTrace(@"CCTrimCardHeaderCell refresh label=%@", [specifier propertyForKey:@"label"] ?: [specifier propertyForKey:@"titleText"]);
    [super refreshCellContentsWithSpecifier:specifier];
    NSString *title = [specifier propertyForKey:@"titleText"];
    if ([title isKindOfClass:[NSString class]]) _title.text = title;
    NSString *sub = [specifier propertyForKey:@"subtitleText"];
    if ([sub isKindOfClass:[NSString class]]) _subtitle.text = sub;
    NSString *count = [specifier propertyForKey:@"countText"];
    if ([count isKindOfClass:[NSString class]]) _count.text = count;
    NSString *icon = [specifier propertyForKey:@"iconName"];
    if ([icon isKindOfClass:[NSString class]]) _markIcon.image = [UIImage systemImageNamed:icon] ?: _markIcon.image;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width, h = self.contentView.bounds.size.height;
    CGFloat m = CCTrimSideMargin(w);
    _card.frame = CGRectMake(m, 12, w - m * 2.0, h - 12);
    _mark.frame = CGRectMake(16, (_card.bounds.size.height - 38) / 2.0, 38, 38);
    _markGradient.frame = _mark.bounds;
    _markIcon.frame = CGRectMake(10, 10, 18, 18);
    _title.frame = CGRectMake(CGRectGetMaxX(_mark.frame) + 12, _mark.frame.origin.y - 1, _card.bounds.size.width - 160, 20);
    _subtitle.frame = CGRectMake(_title.frame.origin.x, _title.frame.origin.y + 23, _card.bounds.size.width - 140, 15);
    CGSize cs = [_count sizeThatFits:CGSizeMake(CGFLOAT_MAX, 20)];
    CGFloat cwid = ceil(cs.width) + 16;
    _count.frame = CGRectMake(_card.bounds.size.width - 16 - cwid, (_card.bounds.size.height - 20) / 2.0, cwid, 20);
}

@end

#pragma mark - Card entry cell

@interface CCTrimCardEntryCell () {
    UIView *_card;
    UIView *_iconBg;
    UIImageView *_iconView;
    UILabel *_title;
    UILabel *_subtitle;
    UILabel *_badge;
    UIImageView *_chevron;
    BOOL _badgeOn;
}
@end

@implementation CCTrimCardEntryCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier specifier:(PSSpecifier *)specifier {
    self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier specifier:specifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        BOOL reservedSpecifier = [[specifier propertyForKey:@"reserved"] boolValue];
        self.selectionStyle = reservedSpecifier ? UITableViewCellSelectionStyleNone : UITableViewCellSelectionStyleDefault;
        self.userInteractionEnabled = !reservedSpecifier;
        self.clipsToBounds = NO;

        _card = [[UIView alloc] initWithFrame:CGRectZero];
        _card.backgroundColor = CCTrimCardColor();
        _card.layer.cornerRadius = 0;
        _card.layer.masksToBounds = YES;
        [self.contentView addSubview:_card];

        _iconBg = [[UIView alloc] initWithFrame:CGRectZero];
        _iconBg.backgroundColor = CCTrimAccentSoftColor();
        _iconBg.layer.cornerRadius = 9;
        _iconBg.layer.cornerCurve = kCACornerCurveContinuous;
        [_card addSubview:_iconBg];

        _iconView = [[UIImageView alloc] initWithFrame:CGRectZero];
        _iconView.tintColor = CCTrimAccentColor();
        _iconView.contentMode = UIViewContentModeScaleAspectFit;
        [_iconBg addSubview:_iconView];

        _title = [[UILabel alloc] initWithFrame:CGRectZero];
        _title.font = [UIFont systemFontOfSize:14.5 weight:UIFontWeightSemibold];
        _title.textColor = CCTrimInkColor();
        [_card addSubview:_title];

        _subtitle = [[UILabel alloc] initWithFrame:CGRectZero];
        _subtitle.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
        _subtitle.textColor = CCTrimMutedColor();
        _subtitle.lineBreakMode = NSLineBreakByTruncatingTail;
        [_card addSubview:_subtitle];

        _badge = [[UILabel alloc] initWithFrame:CGRectZero];
        _badge.font = [UIFont systemFontOfSize:10 weight:UIFontWeightHeavy];
        _badge.textAlignment = NSTextAlignmentCenter;
        _badge.layer.cornerRadius = 10;
        _badge.layer.cornerCurve = kCACornerCurveContinuous;
        _badge.layer.masksToBounds = YES;
        [_card addSubview:_badge];

        _chevron = [[UIImageView alloc] initWithFrame:CGRectZero];
        _chevron.image = [UIImage systemImageNamed:@"chevron.right" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:12 weight:UIImageSymbolWeightSemibold]];
        _chevron.tintColor = [UIColor tertiaryLabelColor];
        _chevron.contentMode = UIViewContentModeScaleAspectFit;
        [_card addSubview:_chevron];

        UIView *line = [[UIView alloc] initWithFrame:CGRectZero];
        line.backgroundColor = [UIColor separatorColor];
        line.tag = 9001;
        [_card addSubview:line];
    }
    return self;
}

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier {
    if (!specifier) return;
    CCTrimPrefsTrace(@"CCTrimCardEntryCell refresh label=%@", [specifier propertyForKey:@"label"] ?: [specifier propertyForKey:@"titleText"]);
    [super refreshCellContentsWithSpecifier:specifier];
    NSString *title = [specifier propertyForKey:@"titleText"];
    if ([title isKindOfClass:[NSString class]]) _title.text = title;
    NSString *sub = [specifier propertyForKey:@"subtitleText"];
    if ([sub isKindOfClass:[NSString class]]) _subtitle.text = sub;
    NSString *icon = [specifier propertyForKey:@"iconName"];
    if ([icon isKindOfClass:[NSString class]]) _iconView.image = [UIImage systemImageNamed:icon] ?: [UIImage systemImageNamed:@"circle"];
    NSString *badge = [specifier propertyForKey:@"badgeText"];
    NSString *badgeKey = [specifier propertyForKey:@"badgeKey"];
    if ([badgeKey isKindOfClass:[NSString class]] && badgeKey.length) {
        CFStringRef domain = CFSTR("com.cctrim.prefs");
        CFPreferencesAppSynchronize(domain);
        Boolean valid = false;
        Boolean v = CFPreferencesGetAppBooleanValue((__bridge CFStringRef)badgeKey, domain, &valid);
        BOOL on = valid ? (v != 0) : [[specifier propertyForKey:@"default"] boolValue];
        NSString *onText = [specifier propertyForKey:@"badgeOnText"];
        NSString *offText = [specifier propertyForKey:@"badgeOffText"];
        badge = on ? (onText.length ? onText : @"开启") : (offText.length ? offText : @"关闭");
        _badgeOn = on;
    } else {
        _badgeOn = [[specifier propertyForKey:@"badgeOn"] boolValue];
    }
    _badge.hidden = !([badge isKindOfClass:[NSString class]] && badge.length);
    _badge.text = _badge.hidden ? @"" : badge;
    _badge.backgroundColor = _badgeOn ? CCTrimBadgeGreenBG() : CCTrimBadgeGrayBG();
    _badge.textColor = _badgeOn ? CCTrimBadgeGreenText() : CCTrimMutedColor();
    BOOL reserved = [[specifier propertyForKey:@"reserved"] boolValue];
    self.selectionStyle = reserved ? UITableViewCellSelectionStyleNone : UITableViewCellSelectionStyleDefault;
    self.userInteractionEnabled = !reserved;
    _iconBg.backgroundColor = reserved ? [UIColor tertiarySystemGroupedBackgroundColor] : CCTrimAccentSoftColor();
    _iconView.tintColor = reserved ? [UIColor tertiaryLabelColor] : CCTrimAccentColor();
    _title.textColor = reserved ? CCTrimMutedColor() : CCTrimInkColor();
    [self setNeedsLayout];
}

- (void)setHighlighted:(BOOL)highlighted animated:(BOOL)animated {
    [super setHighlighted:highlighted animated:animated];
    [UIView animateWithDuration:0.12 animations:^{
        self->_card.backgroundColor = highlighted ? CCTrimAccentSoftColor() : CCTrimCardColor();
    }];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width, h = self.contentView.bounds.size.height;
    CGFloat m = CCTrimSideMargin(w);
    _card.frame = CGRectMake(m, 0, w - m * 2.0, h);
    CGFloat cw = _card.bounds.size.width;

    _iconBg.frame = CGRectMake(16, (h - 32) / 2.0, 32, 32);
    _iconView.frame = CGRectMake(7.5, 7.5, 17, 17);

    CGFloat badgeW = 0;
    if (!_badge.hidden) {
        CGSize bs = [_badge sizeThatFits:CGSizeMake(CGFLOAT_MAX, 20)];
        badgeW = ceil(bs.width) + 16;
    }
    CGFloat chevronX = cw - 16 - 8;
    _chevron.frame = CGRectMake(chevronX, (h - 14) / 2.0, 8, 14);
    if (!_badge.hidden) {
        _badge.frame = CGRectMake(chevronX - 8 - badgeW, (h - 20) / 2.0, badgeW, 20);
    }

    CGFloat textX = 16 + 32 + 11;
    CGFloat textRight = (_badge.hidden ? chevronX - 8 : _badge.frame.origin.x - 8);
    _title.frame = CGRectMake(textX, h / 2.0 - 18, textRight - textX, 19);
    _subtitle.frame = CGRectMake(textX, h / 2.0 + 3, textRight - textX, 14);

    UIView *line = [_card viewWithTag:9001];
    if (line) line.frame = CGRectMake(16, h - 0.5, cw - 32, 0.5);
}

@end

#pragma mark - Card footer cell

@interface CCTrimCardFooterCell () {
    UIView *_card;
    UILabel *_label;
    CAShapeLayer *_dash;
}
@end

@implementation CCTrimCardFooterCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier specifier:(PSSpecifier *)specifier {
    self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier specifier:specifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.clipsToBounds = NO;

        _card = [[UIView alloc] initWithFrame:CGRectZero];
        _card.backgroundColor = CCTrimCardColor();
        _card.layer.cornerRadius = 16;
        _card.layer.cornerCurve = kCACornerCurveContinuous;
        _card.layer.maskedCorners = kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner;
        _card.layer.masksToBounds = YES;
        [self.contentView addSubview:_card];

        _dash = [CAShapeLayer layer];
        _dash.strokeColor = [UIColor separatorColor].CGColor;
        _dash.lineWidth = 1.0 / [UIScreen mainScreen].scale;
        _dash.lineDashPattern = @[@3, @3];
        _dash.fillColor = nil;
        [_card.layer addSublayer:_dash];

        _label = [[UILabel alloc] initWithFrame:CGRectZero];
        _label.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightRegular];
        _label.textColor = CCTrimMutedColor();
        _label.text = @"＋ 后续新增功能会直接加到这张卡片里，不再拆分类";
        [_card addSubview:_label];
    }
    return self;
}

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier {
    if (!specifier) return;
    CCTrimPrefsTrace(@"CCTrimCardFooterCell refresh label=%@", [specifier propertyForKey:@"label"] ?: [specifier propertyForKey:@"titleText"]);
    [super refreshCellContentsWithSpecifier:specifier];
    NSString *text = [specifier propertyForKey:@"footerText"];
    if ([text isKindOfClass:[NSString class]] && text.length) _label.text = text;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width, h = self.contentView.bounds.size.height;
    CGFloat m = CCTrimSideMargin(w);
    _card.frame = CGRectMake(m, 0, w - m * 2.0, h - 10);
    _label.frame = CGRectMake(16, 0, _card.bounds.size.width - 32, _card.bounds.size.height);
    UIBezierPath *p = [UIBezierPath bezierPath];
    [p moveToPoint:CGPointMake(16, 0.5)];
    [p addLineToPoint:CGPointMake(_card.bounds.size.width - 16, 0.5)];
    _dash.path = p.CGPath;
    _dash.frame = _card.bounds;
}

@end
