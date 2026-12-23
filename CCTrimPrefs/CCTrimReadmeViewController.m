#import "CCTrimListControllers.h"

@implementation CCTrimReadmeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"CCTrim 说明";
    self.view.backgroundColor = [UIColor systemGroupedBackgroundColor];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:scroll];

    UITextView *textView = [[UITextView alloc] initWithFrame:CGRectMake(16, 16,
        CGRectGetWidth(self.view.bounds) - 32, CGRectGetHeight(self.view.bounds) - 32)];
    textView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    textView.editable = NO;
    textView.backgroundColor = [UIColor clearColor];
    textView.textColor = [UIColor labelColor];
    textView.font = [UIFont systemFontOfSize:14];
    textView.dataDetectorTypes = UIDataDetectorTypeLink;

    NSString *readme = @"CCTrim · 控制中心外观自定义\nVersion: 1.0.0 (RootHide / arm64e)\n\n"
    "【路径及命名规则说明】\n"
    "无根: /var/jb/var/mobile/Library/CCTrim.bundle/(自定义文件夹名字)/\n"
    "隐根: [jbroot]/var/mobile/Library/CCTrim.bundle/(自定义文件夹名字)/\n"
    "如果您不懂 [jbroot] 是什么，请前往 roothide 官方源 (https://roothide.github.io/) 安装越狱版 Filza。\n\n"
    "【模块美化支持功能说明】\n"
    "和挂载一样，main.caml 可以纯代码，也可以用图片当图标。\n"
    "路径: (自定义文件夹名字)/Bundle/\n"
    "深色模式模块的 StyleMode.ca 需放在 Bundle/AppearanceModule.bundle/\n"
    "亮度滑块展开后的深色模式按钮 StyleMode.ca 需放在 Bundle/DisplayModule.bundle/\n"
    "其他 .ca 直接放在 Bundle/ 目录下。\n\n"
    "【模块图标支持功能说明】\n"
    "路径: (自定义文件夹名字)/Symbols/\n"
    "系统 SF 图标: 以 <SF图标名字@3x.png> 命名放入 Symbols 目录。\n"
    "路径: (自定义文件夹名字)/Assets/\n"
    "Assets.car 中的图标: 以 <原图片名字@3x.png> 命名放入 Assets 目录。\n"
    "路径: (自定义文件夹名字)/AppIcon/\n"
    "App 类型模块: 以 <模块标识符@3x.png> 命名放入 AppIcon 目录。\n\n"
    "【致谢】\n"
    "原始开发作者: fiore (@TheDonatoFiore)\n"
    "后续开发作者: P2KDev (github.com/p2kdev)\n"
    "部分开源功能:\n"
    "  level3tjg - 开源代码: BetterCCBrightness\n"
    "  Nightwind - 开源代码: HorizontalSliders\n"
    "CCTrim 为独立新插件，包名与偏好域均独立于旧版，可与旧版共存。\n"
    "图标与设置页原型由 CCTrim Project 设计。\n";

    textView.text = readme;
    [scroll addSubview:textView];
}

@end
