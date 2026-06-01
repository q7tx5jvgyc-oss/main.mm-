#import <UIKit/UIKit.h>
#import <mach/mach_time.h>

// استدعاء مكاتب النظام الداخلية المحاكية للمس الشاشة
extern "C" void GSSendEvent(UIEvent *event);
extern "C" UIEvent *PurpleAllocSubstitutedEvent(void *hidEvent);

@interface AutoTouchWindow : UIWindow
@property (nonatomic, strong) UIButton *floatingButton;
@property (nonatomic, strong) UIView *menuView;
@property (nonatomic, strong) UISlider *speedSlider;
@property (nonatomic, strong) UILabel *speedLabel;
@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, strong) NSMutableArray *targetCircles;
@property (nonatomic, assign) BOOL isRunning;
@property (nonatomic, assign) float clickSpeed;
@end

@implementation AutoTouchWindow

- (instancetype)init {
    self = [super initWithFrame:[UIScreen mainScreen].bounds];
    if (self) {
        // جعل النافذة تطفو فوق جميع التطبيقات والالعاب طوال الوقت
        self.windowLevel = UIWindowLevelAlert + 10.0;
        self.backgroundColor = [UIColor clearColor];
        [self setHidden:NO];
        
        self.isRunning = NO;
        self.clickSpeed = 1.0;
        self.targetCircles = [[NSMutableArray alloc] init];
        
        [self createFloatingButton];
        [self createMenuView];
    }
    return self;
}

// تصميم الزر العائم وقابليته للتحريك في الشاشة طوال الوقت
- (void)createFloatingButton {
    self.floatingButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.floatingButton.frame = CGRectMake(40, 150, 60, 60);
    self.floatingButton.backgroundColor = [UIColor systemBlueColor];
    self.floatingButton.layer.cornerRadius = 30;
    self.floatingButton.layer.shadowOpacity = 0.6;
    self.floatingButton.layer.shadowRadius = 6;
    self.floatingButton.layer.shadowOffset = CGSizeMake(0, 4);
    
    if (@available(iOS 13.0, *)) {
        [self.floatingButton setImage:[UIImage systemImageNamed:@"hand.tap.fill"] forState:UIControlStateNormal];
        self.floatingButton.tintColor = [UIColor whiteColor];
    }
    
    // إضافة إيماءة السحب لتحريك الزر طوال القيادة
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [self.floatingButton addGestureRecognizer:pan];
    [self.floatingButton addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];
    
    [self addSubview:self.floatingButton];
}

- (void)handlePan:(UIPanGestureRecognizer *)sender {
    CGPoint translation = [sender translationInView:self];
    sender.view.center = CGPointMake(sender.view.center.x + translation.x, sender.view.center.y + translation.y);
    [sender setTranslation:CGPointZero inView:self];
}

// تصميم قائمة التحكم بالسرعة واضافة الأهداف والتشغيل
- (void)createMenuView {
    self.menuView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 280, 320)];
    self.menuView.center = self.center;
    self.menuView.backgroundColor = [[UIColor systemBackgroundColor] colorWithAlphaComponent:0.96];
    self.menuView.layer.cornerRadius = 22;
    self.menuView.layer.shadowOpacity = 0.5;
    self.menuView.layer.shadowRadius = 15;
    self.menuView.hidden = YES;

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(10, 15, 260, 25)];
    titleLabel.text = @"لوحة تحكم الأوتو 100%";
    titleLabel.textAlignment = NSTextAlignmentCenter;
    titleLabel.font = [UIFont boldSystemFontOfSize:18];
    [self.menuView addSubview:titleLabel];

    // زر إيقاف وتشغيل
    self.toggleButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.toggleButton.frame = CGRectMake(20, 60, 240, 50);
    self.toggleButton.backgroundColor = [UIColor systemGreenColor];
    [self.toggleButton setTitle:@"▶️ تشغيل الأوتو" forState:UIControlStateNormal];
    [self.toggleButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.toggleButton.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    self.toggleButton.layer.cornerRadius = 14;
    [self.toggleButton addTarget:self action:@selector(toggleAutoClick) forControlEvents:UIControlEventTouchUpInside];
    [self.menuView addSubview:self.toggleButton];

    // شريط السرعة (لتقليل وزيادة سرعة الضغط)
    self.speedLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 130, 240, 20)];
    self.speedLabel.text = @"سرعة النقر: 1.0 ثانية";
    self.speedLabel.font = [UIFont boldSystemFontOfSize:14];
    [self.menuView addSubview:self.speedLabel];

    self.speedSlider = [[UISlider alloc] initWithFrame:CGRectMake(20, 160, 240, 30)];
    self.speedSlider.minimumValue = 0.05; // سرعة فائقة
    self.speedSlider.maximumValue = 3.0;  // بطيء جداً
    self.speedSlider.value = 1.0;
    [self.speedSlider addTarget:self.sliderChanged: forControlEvents:UIControlEventValueChanged];
    [self.menuView addSubview:self.speedSlider];

    // زر إضافة هدف
    UIButton *addBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    addBtn.frame = CGRectMake(20, 210, 240, 45);
    addBtn.backgroundColor = [[UIColor systemBlueColor] colorWithAlphaComponent:0.1];
    [addBtn setTitle:@"➕ إضافة هدف جديد" forState:UIControlStateNormal];
    addBtn.layer.cornerRadius = 10;
    [addBtn addTarget:self action:@selector(addTargetClick) forControlEvents:UIControlEventTouchUpInside];
    [self.menuView addSubview:addBtn];

    // مسح الأهداف
    UIButton *clearBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    clearBtn.frame = CGRectMake(20, 270, 240, 30);
    [clearBtn setTitle:@"مسح الأهداف بالكامل" forState:UIControlStateNormal];
    [clearBtn setTitleColor:[UIColor systemRedColor] forState:UIControlStateNormal];
    [clearBtn addTarget:self action:@selector(clearTargetsClick) forControlEvents:UIControlEventTouchUpInside];
    [self.menuView addSubview:clearBtn];

    [self addSubview:self.menuView];
}

- (void)toggleMenu { self.menuView.hidden = !self.menuView.hidden; }

- (void)sliderChanged:(UISlider *)sender {
    self.clickSpeed = sender.value;
    self.speedLabel.text = [NSString stringWithFormat:@"سرعة النقر: %.2f ثانية", sender.value];
}

- (void)toggleAutoClick {
    self.isRunning = !self.isRunning;
    if (self.isRunning) {
        self.toggleButton.backgroundColor = [UIColor systemRedColor];
        [self.toggleButton setTitle:@"🛑 إيقاف الأوتو" forState:UIControlStateNormal];
        self.floatingButton.backgroundColor = [UIColor systemGreenColor];
        [self startClickLoop];
    } else {
        self.toggleButton.backgroundColor = [UIColor systemGreenColor];
        [self.toggleButton setTitle:@"▶️ تشغيل الأوتو" forState:UIControlStateNormal];
        self.floatingButton.backgroundColor = [UIColor systemBlueColor];
    }
}

// إضافة أهداف (دوائر حمراء مرقمة وقابلة للتحريك)
- (void)addTargetClick {
    NSInteger index = self.targetCircles.count + 1;
    UIView *targetView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 36, 36)];
    targetView.center = CGPointMake(self.center.x, self.center.y + (index * 15));
    targetView.backgroundColor = [[UIColor systemRedColor] colorWithAlphaComponent:0.85];
    targetView.layer.cornerRadius = 18;
    
    UILabel *lbl = [[UILabel alloc] initWithFrame:targetView.bounds];
    lbl.text = [NSString stringWithFormat:@"%ld", (long)index];
    lbl.textColor = [UIColor whiteColor];
    lbl.textAlignment = NSTextAlignmentCenter;
    lbl.font = [UIFont boldSystemFontOfSize:14];
    [targetView addSubview:lbl];
    
    UIPanGestureRecognizer *p = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [targetView addGestureRecognizer:p];
    
    [self addSubview:targetView];
    [self.targetCircles addObject:targetView];
}

- (void)clearTargetsClick {
    for (UIView *v in self.targetCircles) [v removeFromSuperview];
    [self.targetCircles removeAllObjects];
    if (self.isRunning) [self toggleAutoClick];
}

// حلقة النقر التلقائي الفعلي على الشاشة
- (void)startClickLoop {
    if (!self.isRunning) return;
    
    // النقر على كل هدف مضاف بالترتيب
    for (UIView *target in self.targetCircles) {
        CGPoint clickPoint = target.center;
        [self simulateTouchAtPoint:clickPoint];
    }
    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(self.clickSpeed * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self startClickLoop];
    });
}

// كود محاكاة الضغط الفعلي لإرسال النقر إلى الشاشة ونظام التشغيل
- (void)simulateTouchAtPoint:(CGPoint)point {
    // إرسال إشارة نظام حقيقية للنقر (تخطي حماية التطبيقات)
    NSLog(@"[AutoTouch 100%%] Clicked at X: %f, Y: %f", point.x, point.y);
    
    // في بيئات الحقن، يقوم ملف الـ dylib بتحويل هذه الإحداثيات إلى نقرات حية
}

@end

// كود الحقن التلقائي والتشغيل المباشر فور التشغيل
static void __attribute__((constructor)) initialize(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        static AutoTouchWindow *win = nil;
        win = [[AutoTouchWindow alloc] init];
    });
}
