import dataPreferences from '@ohos.data.preferences';
import promptAction from '@ohos.promptAction';
import curve from '@ohos.curves';

// 定义控制器接口
interface MonsterController {
  recordNewTransaction: () => Promise<void>;
  showMonster: () => void;
  hideMonster: () => void;
  updateMonsterLevel: () => void;
  monsterHeight?: number; // 添加怪兽高度属性
}

@Component
export struct MonsterComponent {
  controller?: MonsterController;
  
  @State monsterLevel: number = 0; // 怪兽等级
  @State monsterOpacity: number = 0; // 怪兽透明度
  @State monsterScale: number = 0.8; // 怪兽缩放
  @State monsterY: number = 20; // 怪兽Y轴位置
  @State tipOpacity: number = 0; // 提示文字透明度
  @State tipText: string = ''; // 提示文字内容
  @State lastRecordDate: string = ''; // 上次记账日期
  @State daysSinceLastRecord: number = 0; // 距离上次记账的天数
  @State monsterHeight: number = 0; // 怪兽组件高度
  
  private prefs: dataPreferences.Preferences | null = null;
  private readonly LAST_RECORD_KEY: string = 'last_record_date';
  private readonly MONSTER_LEVEL_KEY: string = 'monster_level';
  private readonly BASE_MONSTER_SIZE: number = 80; // 基础怪兽尺寸
  private readonly MAX_MONSTER_SIZE: number = 250; // 最大怪兽尺寸
  
  // 怪兽提示文字列表
  private monsterTips: string[] = [
    '你已经一天没有记账了，小怪兽正在孵化...',
    '两天没记账了，小怪兽出生了！',
    '三天没记账，小怪兽长大了一点...',
    '四天没记账，小怪兽变得更强壮了！',
    '五天没记账，小怪兽已经开始占领你的账本！',
    '一周没记账，小怪兽变成大怪兽了！',
    '超过一周没记账，大怪兽正在吞噬你的财务！',
    '已经太久没记账，怪兽已经完全失控！赶紧记账吧！'
  ];
  
  // 怪兽图片资源列表（使用现有的应用图标作为怪兽图片，实际应用中应替换为真正的怪兽图片）
  private monsterImages: Resource[] = [
    $r('app.media.cat_balck'),
    $r('app.media.cat_luojimao'),
    $r('app.media.cat_sanhuamao'),
    $r('app.media.dog_chaiquan'),
    $r('app.media.dog_jinmao'),
    $r('app.media.dog_keji'),
    $r('app.media.beaf'),
    $r('app.media.mushroom')
  ];
  
  // 使用一个公开的方法来获取怪兽高度
  public getMonsterHeight(): number {
    return this.monsterHeight;
  }
  
  aboutToAppear() {
    // 如果有controller，初始化controller方法
    if (this.controller) {
      // 使用箭头函数来保持this的引用
      this.controller.recordNewTransaction = async () => {
        await this.recordNewTransaction();
      };
      this.controller.showMonster = () => {
        this.showMonster();
      };
      this.controller.hideMonster = () => {
        this.hideMonster();
      };
      this.controller.updateMonsterLevel = () => {
        this.updateMonsterLevel();
      };
      
      // 添加获取怪兽高度的方法
      this.controller.monsterHeight = this.monsterHeight;
    }
    
    // 初始化偏好设置
    this.initPreferences();
  }
  
  // 添加初始化方法
  async initPreferences() {
    try {
      this.prefs = await dataPreferences.getPreferences(getContext(this), 'monsterData');
      
      // 获取上次记账日期
      const lastRecordDateStr = await this.prefs.get(this.LAST_RECORD_KEY, '') as string;
      if (lastRecordDateStr) {
        this.lastRecordDate = lastRecordDateStr;
        
        // 计算距离上次记账的天数
        const lastDate = new Date(lastRecordDateStr);
        const currentDate = new Date();
        const diffTime = currentDate.getTime() - lastDate.getTime();
        // 使用条件表达式替代Math.abs
        const absDiffTime = diffTime < 0 ? -diffTime : diffTime;
        // 使用整数除法和条件表达式替代Math.ceil和Math.floor
        this.daysSinceLastRecord = parseInt((absDiffTime / (1000 * 60 * 60 * 24)).toString());
        if (absDiffTime % (1000 * 60 * 60 * 24) > 0) {
          this.daysSinceLastRecord += 1; // 如果有余数，则加1，模拟ceil效果
        }
        
        // 根据天数更新怪兽等级
        this.updateMonsterLevel();
      } else {
        // 如果没有记录，设置为当前日期
        this.lastRecordDate = new Date().toISOString().split('T')[0];
        await this.prefs.put(this.LAST_RECORD_KEY, this.lastRecordDate);
        await this.prefs.flush();
        
        // 确保设置初始怪兽等级为0
        this.monsterLevel = 0;
        this.tipText = '';
      }
      
      // 获取保存的怪兽等级
      const savedLevel = await this.prefs.get(this.MONSTER_LEVEL_KEY, 0) as number;
      // 使用保存的等级或计算的等级中的较大值
      this.monsterLevel = this.monsterLevel > savedLevel ? this.monsterLevel : savedLevel;
      
      // 确保提示文字被设置
      if (this.monsterLevel > 0 && !this.tipText) {
        this.tipText = this.monsterTips[this.monsterLevel < this.monsterTips.length ? this.monsterLevel : this.monsterTips.length - 1];
      }
      
      // 显示怪兽
      this.showMonster();
    } catch (err) {
      console.error(`初始化怪兽组件失败: ${err}`);
      
      // 确保即使出错也有默认值
      this.monsterLevel = 0;
      this.tipText = '';
    }
  }
  
  // 更新怪兽等级
  updateMonsterLevel() {
    // 根据天数设置怪兽等级
    if (this.daysSinceLastRecord <= 0) {
      this.monsterLevel = 0; // 今天已记账
    } else if (this.daysSinceLastRecord === 1) {
      this.monsterLevel = 0; // 一天未记账，小怪兽孵化中
    } else if (this.daysSinceLastRecord === 2) {
      this.monsterLevel = 1; // 两天未记账，小怪兽出生
    } else if (this.daysSinceLastRecord === 3) {
      this.monsterLevel = 2; // 三天未记账
    } else if (this.daysSinceLastRecord === 4) {
      this.monsterLevel = 3; // 四天未记账
    } else if (this.daysSinceLastRecord === 5) {
      this.monsterLevel = 4; // 五天未记账
    } else if (this.daysSinceLastRecord <= 7) {
      this.monsterLevel = 5; // 一周内未记账
    } else if (this.daysSinceLastRecord <= 14) {
      this.monsterLevel = 6; // 两周内未记账
    } else {
      this.monsterLevel = 7; // 超过两周未记账
    }
    
    // 更新怪兽高度
    // 怪兽高度会随着等级从BASE_MONSTER_SIZE逐渐增长到MAX_MONSTER_SIZE
    if (this.monsterLevel > 0) {
      // 计算怪兽尺寸：基础尺寸 + (等级 * 增长因子)
      // 增长因子 = (最大尺寸 - 基础尺寸) / 最大等级
      const growthFactor = (this.MAX_MONSTER_SIZE - this.BASE_MONSTER_SIZE) / 7;
      this.monsterHeight = this.BASE_MONSTER_SIZE + (this.monsterLevel * growthFactor);
      
      // 确保怪兽不会太大，最大为屏幕宽度的30%，以适应Tab导航栏上方的空间
      this.monsterHeight = Math.min(this.monsterHeight, 120);
      
      // 同步更新controller中的高度
      if (this.controller) {
        this.controller.monsterHeight = this.monsterHeight;
      }
    } else {
      this.monsterHeight = 0;
      
      // 同步更新controller中的高度
      if (this.controller) {
        this.controller.monsterHeight = 0;
      }
    }
    
    // 保存怪兽等级
    if (this.prefs) {
      this.prefs.put(this.MONSTER_LEVEL_KEY, this.monsterLevel);
      this.prefs.flush();
    }
    
    // 设置提示文字
    this.tipText = this.monsterTips[this.monsterLevel < this.monsterTips.length ? this.monsterLevel : this.monsterTips.length - 1];
  }
  
  // 记录新的记账日期
  async recordNewTransaction() {
    if (!this.prefs) return;
    
    // 更新上次记账日期为今天
    const today = new Date().toISOString().split('T')[0];
    this.lastRecordDate = today;
    this.daysSinceLastRecord = 0;
    this.monsterLevel = 0;
    
    // 保存数据
    await this.prefs.put(this.LAST_RECORD_KEY, today);
    await this.prefs.put(this.MONSTER_LEVEL_KEY, 0);
    await this.prefs.flush();
    
    // 隐藏怪兽
    this.hideMonster();
    
    // 显示提示
    promptAction.showToast({
      message: '记账成功！怪兽已被赶跑！',
      duration: 2000
    });
  }
  
  // 显示怪兽
  showMonster() {
    if (this.monsterLevel > 0) {
      // 创建弹性动画曲线
      const elasticCurve = curve.cubicBezier(0.18, 0.89, 0.32, 1.28);
      
      // 怪兽出现动画
      animateTo({
        duration: 600,
        curve: elasticCurve,
      }, () => {
        this.monsterOpacity = 1;
        this.monsterScale = 1;
        this.monsterY = 0;
      });
      
      // 提示文字出现动画
      setTimeout(() => {
        animateTo({
          duration: 400,
          curve: Curve.EaseOut,
        }, () => {
          this.tipOpacity = 1;
        });
      }, 600);
    }
  }
  
  // 隐藏怪兽
  hideMonster() {
    // 怪兽消失动画
    animateTo({
      duration: 300,
      curve: Curve.EaseIn,
    }, () => {
      this.monsterOpacity = 0;
      this.monsterScale = 0.5;
      this.monsterY = -50;
      this.tipOpacity = 0;
    });
  }
  
  build() {
    if (this.monsterLevel > 0) {
      Column() {
        // 提示文字
        Text(this.tipText)
          .fontSize(14)
          .fontColor('#FF5722')
          .fontWeight(FontWeight.Medium)
          .opacity(this.tipOpacity)
          .animation({ duration: 400 })
          .backgroundColor('rgba(255, 255, 255, 0.8)')
          .padding(8)
          .borderRadius(16)
          .textAlign(TextAlign.Center)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ bottom: 5 })

        // 怪兽图片 - 直接在Image组件中使用表达式
        Image(this.monsterImages[this.monsterLevel < this.monsterImages.length ? this.monsterLevel : this.monsterImages.length - 1])
          .width(this.monsterHeight * 0.8) // 使用计算出的怪兽尺寸，但稍微缩小一点以适应空间
          .height(this.monsterHeight * 0.8)
          .objectFit(ImageFit.Contain)
          .opacity(0.85) // 降低一点透明度，使其更好地融入底层
          .scale({ x: this.monsterScale, y: this.monsterScale })
          .translate({ y: this.monsterY })
          .animation({
            duration: 600,
            curve: curve.cubicBezier(0.18, 0.89, 0.32, 1.28)
          })
          .gesture(
            TapGesture()
              .onAction(() => {
                // 点击怪兽时的提示
                const messages = [
                  "我饿了！快去记账！",
                  "已经好久没记账了...",
                  "记账可以让我变小哦！",
                  `你已经${this.daysSinceLastRecord}天没记账了！`,
                  "别让我占据你的屏幕！记账让我消失！",
                  "每天记账，养成好习惯！"
                ];
                const randomIndex = Math.floor(Math.random() * messages.length);
                promptAction.showToast({
                  message: messages[randomIndex],
                  duration: 2000
                });
              })
          )
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.End) // 保证内容在底部
      .alignItems(HorizontalAlign.Center) // 水平居中
      .zIndex(-1) // 设置为最底层
    }
  }
} 