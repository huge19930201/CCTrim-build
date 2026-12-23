#import <Preferences/PSTableCell.h>
#import <Preferences/PSSpecifier.h>
#import <UIKit/UIKit.h>

// Accent / palette helpers shared by the card-style settings UI.
UIColor *CCTrimAccentColor(void);
UIColor *CCTrimAccentSoftColor(void);
UIColor *CCTrimCardColor(void);
UIColor *CCTrimCanvasColor(void);
UIColor *CCTrimMutedColor(void);
UIColor *CCTrimInkColor(void);

// Root page hero banner (gradient card).
@interface CCTrimHeroView : UIView
@end

// Root page card header (icon mark + title + subtitle + count badge).
@interface CCTrimCardHeaderCell : PSTableCell
@end

// Root page card row (icon + title + subtitle + badge + chevron).
@interface CCTrimCardEntryCell : PSTableCell
@end

// Root page card footer note.
@interface CCTrimCardFooterCell : PSTableCell
@end

// Rounded white card background for detail-page rows.
void CCTrimInstallCardBackground(UITableViewCell *cell, BOOL first, BOOL last);
