// 导入所需模块
import router from '@ohos.router';
import dataPreferences from '@ohos.data.preferences';
import promptAction from '@ohos.promptAction';
import curve from '@ohos.curves';
import { SymbolGlyphModifier } from '@kit.ArkUI'
import image from '@ohos.multimedia.image';
import common from '@ohos.app.ability.common';
import { RecordFoodPage } from './record_food';
import { FunctionSelectPage } from './function_select';
import { DetailFoodRecord } from './record_food';
import { StatisticsPage } from './StatisticsPage';
import { notificationManager } from '@kit.NotificationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { ColorUtils } from '../utils/ColorUtils';
import { MonsterComponent } from '../components/MonsterComponent';

// 导入MonsterController接口
interface MonsterController {
  recordNewTransaction: () => Promise<void>;
  showMonster: () => void;
  hideMonster: () => void;
  updateMonsterLevel: () => void;
  monsterHeight?: number; // 怪兽高度，用于影响布局
}

const TAG: string = '[PublishOperation]';
const DOMAIN_NUMBER: number = 0xFF00;

// 定义食物记录接口（简化版本，用于兼容旧数据）
export interface FoodRecord {
  date: string;
  food: string;
  price: string;
}

// 创建一个应用级别的事件总线，用于组件间通信
AppStorage.SetOrCreate('refreshStatisticsFlag', false);
AppStorage.SetOrCreate('lastRefreshTimestamp', 0);
AppStorage.SetOrCreate('budgetPercentage', 0); // 预算使用百分比

@Entry
@Component
export struct MainPage {
  @State showWelcome: boolean = true; // 控制欢迎页显示
  @State foodName: string = ''; // 食物名称
  @State price: string = ''; // 食物价格
  @State currentDate: string = new Date().toLocaleDateString(); // 当前日期
  @State savedRecords: Array<DetailFoodRecord | FoodRecord> = []; // 已保存的食物记录，支持新旧两种格式
  private prefs: dataPreferences.Preferences | null = null; // 数据偏好设置实例
  @State showSidebar: boolean = false; // 控制侧边栏显示
  @State randomEmoji: string = ''; // 随机表情
  @State offsetX: number = 0; // 侧边栏滑动偏移量
  @State positionX: number = 0; // 侧边栏初始位置
  @State sidebarWidth: number = 280; // 侧边栏宽度
  @State textRotation: number = 0;  // 文字旋转状态
  @State moneyRotation: number = 0; // 金额区域旋转状态
  @State symbolModifier1: SymbolGlyphModifier = new SymbolGlyphModifier($r('sys.symbol.ohos_wifi'));
  @State symbolModifier2: SymbolGlyphModifier = new SymbolGlyphModifier($r('sys.symbol.ellipsis_bubble'));
  @State currentIndex: number = 0; // 当前选中的底部导航项
  @State needRefresh: boolean = false; // 是否需要刷新数据
  @State monthlyBudget: number = 2000; // 月度预算
  @State monthlySpent: number = 0; // 月度支出
  @State budgetPercentage: number = 0; // 预算使用百分比

  // 添加对MonsterComponent的引用
  @State monsterComponentKey: string = 'monsterComponent' + Date.now();
  @State monsterVisible: boolean = true; // 控制怪兽是否可见
  monsterComponentController: MonsterController = {
    recordNewTransaction: async () => {
      console.info('记录新交易的占位方法，将被MonsterComponent替换');
    },
    showMonster: () => {
      console.info('显示怪兽的占位方法，将被MonsterComponent替换');
      this.monsterVisible = true;
    },
    hideMonster: () => {
      console.info('隐藏怪兽的占位方法，将被MonsterComponent替换');
      this.monsterVisible = false;
    },
    updateMonsterLevel: () => {
      console.info('更新怪兽等级的占位方法，将被MonsterComponent替换');
    },
    monsterHeight: 0 // 初始怪兽高度为0
  };

  // 下拉刷新控制
  @State isRefreshing: boolean = false;

  private isPageVisible: boolean = true;

  private emojiList: string[] = [
    '(￣▽￣)／', '(oﾟ▽ﾟ)o', 'ヾ(◍°∇°◍)ﾉﾞ', 'ヾ(๑╹◡╹)ﾉ"',
    '(◕ᴗ◕✿)', '(ૢ˃ꌂ˂⁎)', 'φ(≧ω≦*)♪', '★´∀｀★',
    'ψ(｀∇´)ψ', '(☆^O^☆)', 'ﾍ(ﾟ∀ﾟﾍ)ｱﾋｬ', '[]~(￣▽￣)~*', '0＾）吞！'
  ];

  private getRandomEmoji(): string {
    const randomIndex = Math.floor(Math.random() * this.emojiList.length);
    return this.emojiList[randomIndex];
  }

  private getRandomFoodPhrase(): string {
    const phrases = [
      "炭水の恶魔在召唤我！",
      "本座宣布接管你的消化系统！",
      "这不是食物，是液态的胜利！",
      "大地母亲的馈赠在舌尖炸裂！",
      "这口感是火山爆发级的震撼！",
      "每一口都在吸收天地精华！",
      "味觉神经啊，开始你们的进化！",
      "火锅沸腾之时，即是万物归一之日！",
      "吃出次元裂缝！",
      "这饭，是因果律武器！",
      "吃与被吃，是宇宙的永恒命题……（咬）",
      "这包子，蕴含着薛定谔的馅料！",
      "每一粒米饭，都是时空的碎片！",
      "舌尖上的独裁！",
      "饱了，但还想征服！",
      "一口悟道，两口飞升！",
      "嗝~大道至简！",
      "饿鬼道，开！",
      "味觉领域展开！"
    ];
    const randomIndex = Math.floor(Math.random() * phrases.length);
    return phrases[randomIndex];
  }

  async aboutToAppear() {
    // 初始化数据
    try {
      this.prefs = await dataPreferences.getPreferences(getContext(this), 'foodRecords');
      await this.loadRecords();

      // 生成随机表情
      this.randomEmoji = this.getRandomEmoji();
      
      // 加载预算设置
      await this.loadBudgetSettings();
      
      // 计算月度支出和预算百分比
      await this.calculateMonthlySpending();
    } catch (err) {
      console.error(`初始化失败: ${JSON.stringify(err)}`);
    }

    // 检查是否需要刷新
    const params = router.getParams();
    if (params) {
      const refresh = (params as Record<string, boolean>).refresh;
      const refreshStats = (params as Record<string, boolean>).refreshStats;

      if (refresh === true) {
        this.needRefresh = true;

        // 立即再次加载记录
        this.loadRecords();

        // 如果需要刷新统计页面，将索引设置为统计标签
        if (refreshStats === true) {
          console.info('检测到需要刷新统计数据');
          // 将当前页切换到统计标签
          this.currentIndex = 3;
          // 使用AppStorage设置刷新标志，通知统计页面刷新
          AppStorage.SetOrCreate('refreshStatisticsFlag', true);
          AppStorage.SetOrCreate('lastRefreshTimestamp', 0); // 强制刷新
        }
      }
    }
  }

  // 页面每次可见时触发
  onPageShow() {
    // 设置页面可见标志
    this.isPageVisible = true;

    // 每次页面显示时刷新数据
    this.loadRecords().then(() => {
      // 重新计算月度支出和预算百分比
      this.calculateMonthlySpending();
    });
    
    // 检查是否从预算页面返回
    const params = router.getParams();
    if (params && (params as Record<string, boolean>).fromBudget === true) {
      console.info('从预算页面返回，立即刷新预算数据');
      this.refreshBudgetData();
    }

    // 检查是否需要刷新统计页面
    if (this.needRefresh && this.currentIndex === 3) {
      console.info('页面显示，检测到需要刷新统计标志');
      // 设置刷新标志，将通过AppStorage通知统计页面
      AppStorage.SetOrCreate('refreshStatisticsFlag', true);
      this.needRefresh = false;
    }
  }
  
  // 刷新预算数据
  async refreshBudgetData() {
    try {
      console.info('开始刷新预算数据');
      
      // 从预算设置中获取最新数据
      const budgetPrefs = await dataPreferences.getPreferences(getContext(this), 'budgetSettings');
      
      // 获取月度预算
      const monthlyBudget = await budgetPrefs.get('monthlyBudget', 2000);
      if (typeof monthlyBudget === 'number') {
        this.monthlyBudget = monthlyBudget;
        console.info(`刷新预算数据，获取到月度预算: ${this.monthlyBudget}`);
      }
      
      // 获取月度支出
      const monthlySpent = await budgetPrefs.get('monthlySpent', 0);
      if (typeof monthlySpent === 'number') {
        this.monthlySpent = monthlySpent;
        console.info(`刷新预算数据，获取到月度支出: ${this.monthlySpent}`);
      }
      
      // 获取预算百分比
      const budgetPercentage = await budgetPrefs.get('budgetPercentage', 0);
      if (typeof budgetPercentage === 'number') {
        this.budgetPercentage = budgetPercentage;
        console.info(`刷新预算数据，获取到预算百分比: ${this.budgetPercentage}%`);
      } else {
        // 如果没有存储的预算百分比，重新计算
        await this.calculateMonthlySpending();
      }
      
      console.info('预算数据刷新完成');
    } catch (err) {
      console.error(`刷新预算数据失败: ${JSON.stringify(err)}`);
      
      // 如果获取失败，尝试重新计算
      await this.calculateMonthlySpending();
    }
  }

  // 页面隐藏时触发
  onPageHide() {
    // 设置页面不可见标志
    this.isPageVisible = false;
  }

  // 从数据库加载记录
  async loadRecords() {
    if (!this.prefs) return;

    try {
      const allValues = await this.prefs.getAll() as Record<string, dataPreferences.ValueType>;

      const records = Object.entries(allValues)
        .map((entry) => {
          try {
            // 使用交叉类型确保基本接口实现
            interface ParsedFoodRecord {
              date: string;
              food: string;
              price: string;
            }

            interface ParsedDetailRecord extends ParsedFoodRecord {
              tags?: string[];
              image?: string | null;
              images?: string[];
              description?: string;
              autoTime?: boolean;
              timestamp?: string;
            }

            const parsedRecord = JSON.parse(entry[1] as string) as ParsedDetailRecord;

            // 检查是否为新格式记录
            if (parsedRecord.tags !== undefined) {
              // 确保所有属性都存在
              const detailRecord: DetailFoodRecord = {
                date: parsedRecord.date || '',
                food: parsedRecord.food || '',
                price: parsedRecord.price || '',
                tags: parsedRecord.tags || [],
                image: parsedRecord.image || null,
                images: parsedRecord.images || [],
                description: parsedRecord.description || '',
                autoTime: parsedRecord.autoTime !== undefined ? parsedRecord.autoTime : true,
                timestamp: parsedRecord.timestamp || new Date().getTime().toString()
              };
              return detailRecord;
            } else {
              // 处理旧格式记录
              const simpleRecord: FoodRecord = {
                date: parsedRecord.date || '',
                food: parsedRecord.food || '',
                price: parsedRecord.price || ''
              };

              // 统一格式化日期
              if (simpleRecord.date && !simpleRecord.date.includes('/')) {
                try {
                  const date = new Date(simpleRecord.date);
                  if (!isNaN(date.getTime())) {
                    simpleRecord.date = `${date.getFullYear()}/${String(date.getMonth() + 1).padStart(2, '0')}/${String(date.getDate()).padStart(2, '0')}`;
                  }
                } catch (e) {
                  console.error(`日期格式化失败: ${JSON.stringify(e)}`);
                }
              }
              return simpleRecord;
            }
          } catch (e) {
            console.error(`解析记录失败: ${JSON.stringify(e)}`);
            return null;
          }
        })
        .filter((record) => record !== null)
        .sort((a, b) => {
          if (!a || !b) return 0;

          // 使用timestamp排序，如果没有timestamp则使用日期
          const getTime = (record: FoodRecord | DetailFoodRecord): number => {
            if ((record as DetailFoodRecord).timestamp !== undefined) {
              return parseInt((record as DetailFoodRecord).timestamp) || 0;
            } else {
              try {
                return new Date(record.date).getTime();
              } catch (e) {
                return 0;
              }
            }
          };

          const timeA = getTime(a);
          const timeB = getTime(b);

          return timeB - timeA; // 降序排列，确保最新记录在最上面
        });

      this.savedRecords = records as Array<DetailFoodRecord | FoodRecord>;
      console.info(`加载了 ${this.savedRecords.length} 条记录`);
    } catch (err) {
      console.error(`加载记录失败: ${JSON.stringify(err)}`);
      promptAction.showToast({
        message: '加载记录失败',
        duration: 2000
      });
    }
  }

  // 计算总花费
  calculateTotalSpending(): number {
    return this.savedRecords.reduce((sum, item) => sum + Number(item.price), 0);
  }

  // 打开记录详情页
  openRecordDetail(record: DetailFoodRecord | FoodRecord, index: number) {
    // 如果是旧格式记录，转换为新格式
    let detailRecord: DetailFoodRecord;

    // 检查是否有tags属性确定是否为DetailFoodRecord
    const hasDetailProps = (r: DetailFoodRecord | FoodRecord): boolean => {
      return (r as DetailFoodRecord).tags !== undefined;
    };

    if (hasDetailProps(record)) {
      // 创建一个新对象而不是使用展开运算符
      const r = record as DetailFoodRecord;
      detailRecord = {
        date: r.date,
        food: r.food,
        price: r.price,
        tags: r.tags,
        image: r.image,
        images: r.images,
        description: r.description,
        autoTime: r.autoTime,
        timestamp: r.timestamp
      };
    } else {
      // 创建一个新的DetailFoodRecord对象
      detailRecord = {
        date: record.date,
        food: record.food,
        price: record.price,
        tags: [],
        image: null,
        images: [],
        description: '',
        autoTime: true,
        timestamp: new Date(record.date).getTime().toString()
      };
    }

    // 导航到详情页
    router.pushUrl({
      url: 'pages/record_detail',
      params: {
        recordDetail: JSON.stringify(detailRecord)
      }
    });
  }

  // 替换当前的deleteRecord方法
  async deleteRecord(index: number) {
    if (!this.prefs) return;

    try {
      // 获取要删除的记录
      if (index < 0 || index >= this.savedRecords.length) {
        console.error(`删除记录失败: 索引越界 ${index}`);
        return;
      }

      const recordToDelete = this.savedRecords[index];

      // 找到要删除记录的键
      let keyToDelete: string | null = null;

      // 通过timestamp查找键（新格式记录）
      if ((recordToDelete as DetailFoodRecord).timestamp !== undefined) {
        const timestamp = (recordToDelete as DetailFoodRecord).timestamp;
        const allValues = await this.prefs.getAll() as Record<string, dataPreferences.ValueType>;

        // 查找与timestamp匹配的键 - 不使用解构赋值
        const entries: Array<[string, dataPreferences.ValueType]> = Object.entries(allValues);
        for (let i = 0; i < entries.length; i++) {
          const entry = entries[i];
          const key = entry[0];
          const value = entry[1];

          try {
            // 使用明确的类型定义
            interface TimestampRecord {
              timestamp: string;
            }
            const record = JSON.parse(value as string) as TimestampRecord;
            if (record.timestamp === timestamp) {
              keyToDelete = key;
              break;
            }
          } catch (e) {
            console.error(`解析记录失败: ${JSON.stringify(e)}`);
          }
        }
      } else {
        // 旧格式记录，尝试通过内容匹配
        const allValues = await this.prefs.getAll() as Record<string, dataPreferences.ValueType>;
        const keys = Object.keys(allValues);

        if (index < keys.length) {
          keyToDelete = keys[index];
        }
      }

      if (keyToDelete) {
        await this.prefs.delete(keyToDelete);
        await this.prefs.flush();

        // 在本地数组中移除该记录
        this.savedRecords.splice(index, 1);

        // 更新视图
        this.savedRecords = [...this.savedRecords];

        // 设置刷新标志，通知统计页面刷新数据
        AppStorage.SetOrCreate('refreshStatisticsFlag', true);
        AppStorage.SetOrCreate('lastRefreshTimestamp', 0); // 强制刷新

        // 更新怪兽状态 - 记录新的记账日期
        // 删除记录也算是一种记账行为，所以也更新怪兽状态
        try {
          if (this.monsterComponentController) {
            this.monsterComponentController.recordNewTransaction();
          }
        } catch (err) {
          console.error(`更新怪兽状态失败: ${JSON.stringify(err)}`);
        }

        promptAction.showToast({ message: '删除成功' });
      } else {
        promptAction.showToast({ message: '找不到要删除的记录' });
      }
    } catch (err) {
      console.error(`删除记录失败: ${JSON.stringify(err)}`);
      promptAction.showToast({ message: '删除失败' });
    }
  }

  // 在Index组件类中添加发送通知的方法
  sendEatingNotification() {
    const TAG: string = '[EatNotification]';
    const DOMAIN_NUMBER: number = 0xFF00;

    // 根据当前时间决定发送什么通知
    const currentHour = new Date().getHours();
    let title = '饮食提醒';
    let content = '';
    let id = 0;

    if (currentHour < 10) {
      // 早上
      content = '别忘记吃饭哦~';
      id = 1;
    } else if (currentHour < 14) {
      // 中午
      content = '记得吃饭！';
      id = 2;
    } else {
      // 晚上
      content = '嘿！吃了吗。';
      id = 3;
    }

    // 构建更简单的通知请求
    let notificationRequest: notificationManager.NotificationRequest = {
      id: id,
      content: {
        notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
        normal: {
          title: title,
          text: content,
          additionalText: '食物记录应用提醒'
        }
      }
    };

    // 检查通知权限并发送通知
    let context = getContext(this) as common.UIAbilityContext;

    notificationManager.isNotificationEnabled()
      .then((enabled) => {
        if (!enabled) {
          promptAction.showToast({ message: '请先开启通知权限' });
          // 尝试请求权限
          return notificationManager.requestEnableNotification();
        } else {
          return Promise.resolve();
        }
      })
      .then(() => {
        return notificationManager.publish(notificationRequest);
      })
      .then(() => {
        console.info('发送通知成功');
        promptAction.showToast({ message: '发送通知成功' });
      })
      .catch((err: BusinessError) => {
        console.error(`发送通知失败，错误码: ${err.code}，信息: ${err.message}`);
        promptAction.showToast({ message: '发送通知失败' });
      });
  }

  // 保留此方法，但在添加新记录时更新怪兽状态
  async saveRecord() {
    if (!this.prefs) return;

    if (!this.foodName.trim() || !this.price.trim()) {
      promptAction.showToast({
        message: '请输入食物名称和价格',
        duration: 2000
      });
      return;
    }

    try {
      const timestamp = new Date().getTime().toString();
      const record: DetailFoodRecord = {
        date: this.currentDate,
        food: this.foodName.trim(),
        price: this.price.trim(),
        tags: [],
        image: null,
        images: [],
        description: '',
        autoTime: true,
        timestamp: timestamp
      };

      await this.prefs.put(timestamp, JSON.stringify(record));
      await this.prefs.flush();

      // 清空输入
      this.foodName = '';
      this.price = '';

      // 重新加载记录
      await this.loadRecords();

      // 更新怪兽状态 - 记录新的记账日期
      try {
        if (this.monsterComponentController) {
          this.monsterComponentController.recordNewTransaction();
        }
      } catch (err) {
        console.error(`更新怪兽状态失败: ${JSON.stringify(err)}`);
      }

      promptAction.showToast({
        message: '保存成功',
        duration: 2000
      });
    } catch (err) {
      console.error(`保存记录失败: ${JSON.stringify(err)}`);
      promptAction.showToast({
        message: '保存失败',
        duration: 2000
      });
    }
  }

  // 加载预算设置
  async loadBudgetSettings() {
    try {
      // 获取预算设置
      const budgetPrefs = await dataPreferences.getPreferences(getContext(this), 'budgetSettings');
      
      // 加载月度预算
      const monthlyBudget = await budgetPrefs.get('monthlyBudget', 2000);
      this.monthlyBudget = Number(monthlyBudget);
      
      console.info(`加载预算设置: 月度预算 ${this.monthlyBudget}`);
    } catch (err) {
      console.error(`加载预算设置失败: ${JSON.stringify(err)}`);
    }
  }
  
  // 计算月度支出和预算百分比
  async calculateMonthlySpending() {
    try {
      // 获取当前月份
      const now = new Date();
      const currentMonth = now.getMonth();
      const currentYear = now.getFullYear();
      
      // 筛选本月记录
      const monthlyRecords = this.savedRecords.filter(record => {
        try {
          let recordDate: Date;
          if (typeof record.date === 'string') {
            recordDate = new Date(record.date);
          } else {
            recordDate = new Date(record.date);
          }
          
          return recordDate.getFullYear() === currentYear && 
                 recordDate.getMonth() === currentMonth;
        } catch (e) {
          console.error(`过滤月度记录失败: ${JSON.stringify(e)}`);
          return false;
        }
      });
      
      // 计算月度总支出
      const calculatedSpent = monthlyRecords.reduce((sum, record) => {
        return sum + parseFloat(record.price || '0');
      }, 0);
      
      // 更新月度支出
      this.monthlySpent = calculatedSpent;
      console.info(`计算得到的月度支出: ${this.monthlySpent}`);
      
      // 从预算设置中获取预算数据
      try {
        const budgetPrefs = await dataPreferences.getPreferences(getContext(this), 'budgetSettings');
        
        // 获取月度预算
        const storedBudget = await budgetPrefs.get('monthlyBudget', 2000);
        if (typeof storedBudget === 'number' && storedBudget > 0) {
          this.monthlyBudget = storedBudget;
          console.info(`从预算设置中获取月度预算: ${this.monthlyBudget}`);
        }
        
        // 计算预算百分比
        if (this.monthlyBudget > 0) {
          this.budgetPercentage = Math.min((this.monthlySpent / this.monthlyBudget) * 100, 100);
          console.info(`计算月度预算百分比: 支出 ${this.monthlySpent}，预算 ${this.monthlyBudget}，百分比 ${this.budgetPercentage}%`);
        } else {
          this.budgetPercentage = 0;
        }
        
        // 保存计算结果到preferences
        await budgetPrefs.put('monthlySpent', this.monthlySpent);
        await budgetPrefs.put('budgetPercentage', this.budgetPercentage);
        await budgetPrefs.flush();
        console.info(`已保存月度支出和预算百分比到preferences: ${this.monthlySpent}元, ${this.budgetPercentage}%`);
        
        // 更新AppStorage
        AppStorage.SetOrCreate('budgetPercentage', this.budgetPercentage);
      } catch (err) {
        console.error(`获取预算设置失败: ${JSON.stringify(err)}`);
        
        // 如果获取失败，使用本地计算的值
        if (this.monthlyBudget > 0) {
          this.budgetPercentage = Math.min((this.monthlySpent / this.monthlyBudget) * 100, 100);
        } else {
          this.budgetPercentage = 0;
        }
      }
      
      return this.budgetPercentage;
    } catch (err) {
      console.error(`计算月度预算百分比失败: ${JSON.stringify(err)}`);
      return 0;
    }
  }

  build() {
    Stack() {
      // 背景层 - 使用渐变背景代替单一图片
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 135,
          colors: [
            [0xFFF8E1, 0.0],
            [0xFFECB3, 0.3],
            [0xFFE0B2, 0.6],
            [0xFFD8A0, 1.0]
          ]
        })
        .expandSafeArea([SafeAreaType.SYSTEM],  [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      
      // 装饰元素 - 右上角
      Image($r('app.media.ic_public_favorite'))
        .width(150)
        .height(150)
        .objectFit(ImageFit.Contain)
        .position({ x: '75%', y: '-5%' })
        .opacity(0.1)
        .rotate({ angle: 15 })
      
      // 装饰元素 - 左下角
      Image($r('app.media.ic_public_fast'))
        .width(150)
        .height(150)
        .objectFit(ImageFit.Contain)
        .position({ x: '-5%', y: '75%' })
        .opacity(0.1)
        .rotate({ angle: -15 })
      
      // 内容层
      Column() {
        // 主内容区域
        Tabs({
          barPosition: BarPosition.End,
          index: this.currentIndex
        }) {
          TabContent() {
            // 首页内容 - 全新设计
            Column() {
              if (this.showWelcome) {
                Column() {
                  // 侧边栏
                  if (this.showSidebar) {
                    Column() {
                      // 侧边栏顶部 - 品牌展示
                      Column() {
                        Row() {
                          Text("EAT")
                            .fontSize(32)
                            .fontWeight(FontWeight.Bold)
                            .fontColor('#FF7043')
                          
                          Blank()
                          
                          Button({ type: ButtonType.Circle }) {
                            Image($r('app.media.ic_public_close'))
                              .width(20)
                              .height(20)
                              .fillColor('#888888')
                          }
                          .width(36)
                          .height(36)
                          .backgroundColor('rgba(255,255,255,0.6)')
                          .onClick(() => {
                            this.showSidebar = false;
                          })
                        }
                        .width('100%')
                        .padding({ left: 24, right: 16, top: 16, bottom: 16 })
                        
                        Text("记录美食，记录生活")
                          .fontSize(14)
                          .fontColor('#888888')
                          .margin({ left: 24, bottom: 24 })
                      }
                      .width('100%')
                      .backgroundColor('rgba(255,255,255,0.3)')

                      // 可滚动的内容区域
                      Scroll() {
                        Column() {
                          // 菜单项
                          this.SidebarMenuItem("预算管理", $r('app.media.money'), () => {
                            router.pushUrl({ url: 'pages/BudgetManagementPage' });
                          })
                          
                          this.SidebarMenuItem("通知设置", $r('app.media.ic_public_ring'), () => {
                            this.sendEatingNotification();
                          })
                          
                          this.SidebarMenuItem("隐私政策", $r('app.media.ic_public_settings'), () => {
                            router.pushUrl({ url: 'pages/Yinsi' })
                          })
                          

                          
                          // 分隔线
                          Divider()
                            .width('85%')
                            .color('rgba(0,0,0,0.1)')
                            .margin({ top: 24, bottom: 24 })
                          
                          // 随机表情和食物短语
                          Column() {
                            Text(this.randomEmoji)
                              .fontSize(32)
                              .textAlign(TextAlign.Center)
                              .width('100%')

                            Text(this.getRandomFoodPhrase())
                              .fontSize(15)
                              .fontColor('#333')
                              .fontWeight(FontWeight.Medium)
                              .backgroundColor('rgba(255,255,255,0.7)')
                              .padding(10)
                              .borderRadius(16)
                              .margin({ top: 10 })
                              .textAlign(TextAlign.Center)
                              .width('85%')
                          }
                          .margin({top: 10, bottom: 30})
                          .align(Alignment.Center)
                          
                          // 致谢区块
                          Column() {
                            Text("开发团队")
                              .fontSize(16)
                              .fontColor('#666')
                              .fontWeight(FontWeight.Bold)
                              .width('85%')
                              .textAlign(TextAlign.Start)
                              .margin({ bottom: 10 })
                              
                            Row() {
                              Column() {
                                Text("Logo设计")
                                  .fontSize(12)
                                  .fontColor('#999')
                                  .margin({ bottom: 4 })
                                Text("槐商")
                                  .fontSize(14)
                                  .fontColor('#333')
                                  .fontWeight(FontWeight.Medium)
                              }
                              .alignItems(HorizontalAlign.Start)
                              .layoutWeight(1)
                              
                              Column() {
                                Text("开发者")
                                  .fontSize(12)
                                  .fontColor('#999')
                                  .margin({ bottom: 4 })
                                Text("想做宇航员的太空人")
                                  .fontSize(14)
                                  .fontColor('#333')
                                  .fontWeight(FontWeight.Medium)
                              }
                              .alignItems(HorizontalAlign.Start)
                              .layoutWeight(1)
                            }
                            .width('85%')
                            
                            Text('意见与建议：3403938458@qq.com')
                              .fontSize(12)
                              .fontColor('#888888')
                              .margin({ top: 20, bottom: 20 })
                              .width('85%')
                          }
                          .margin({ top: 20, bottom: 30 })
                          .alignItems(HorizontalAlign.Start)

                          Column(){
                            Text('      ICP备案号：陕ICP备2025059800号-1A >')
                              .fontSize(12)
                              .fontColor('#888888')
                              .width('85%')
                              .onClick(() => {
                                router.pushUrl({ url: 'pages/ICP' })
                              })

                              //.align(Alignment.Center)
                          }
                          .justifyContent(FlexAlign.Center)
                        }
                        .width('100%')
                        .padding({ bottom: 50 })
                      }
                      .scrollBar(BarState.Off)
                      .edgeEffect(EdgeEffect.Spring)
                      .width('100%')
                      .layoutWeight(1)
                    }
                    .width('80%')
                    .height('100%')
                    .justifyContent(FlexAlign.Start)
                    .backgroundColor('rgba(255,255,255,0.7)')
                    .backdropBlur(20)
                    .position({ x: 0, y: 0 })
                    .zIndex(10)
                    .translate({
                      x: this.showSidebar ? this.offsetX : -this.sidebarWidth + this.offsetX
                    })
                    .animation({
                      duration: 300,
                      curve: curve.springMotion()
                    })
                    .gesture(
                      PanGesture()
                        .onActionUpdate((event?: GestureEvent) => {
                          if (event) {
                            animateTo({
                              duration: 0,
                              curve: Curve.Linear
                            }, () => {
                              this.offsetX = this.positionX + event.offsetX;
                            });
                          }
                        })
                        .onActionEnd(() => {
                          if (this.offsetX < -100) {
                            this.showSidebar = false;
                          }
                          this.positionX = 0;
                          this.offsetX = 0;
                        })
                    )
                  }
                  
                  // 头部区域 - 现代化设计
                  Row() {
                    Button({ type: ButtonType.Circle }) {
                      Image($r('app.media.ic_public_view_list_filled'))
                        .width(24)
                        .height(24)
                        .fillColor('#555555')
                    }
                    .backgroundColor('rgba(255,255,255,0.8)')
                    .width(40)
                    .height(40)
                    .onClick(() => {
                      this.randomEmoji = this.getRandomEmoji();
                      this.showSidebar = true;
                    })
                    
                    Blank()
                    
                    Button({ type: ButtonType.Circle }) {
                      Image($r('app.media.day_13'))
                        .width(24)
                        .height(24)
                        .fillColor('#555555')
                    }
                    .backgroundColor('rgba(255,255,255,0.8)')
                    .width(40)
                    .height(40)
                    .onClick(() => {
                      router.pushUrl({
                        url: 'pages/CalendarPage',
                        params: {
                          records: JSON.stringify(this.savedRecords)
                        }
                      });
                    })
                  }
                  .width('100%')
                  .padding({ left: 20, right: 20, top: 12, bottom: 0 })
                  
                  // 用户欢迎区域
                  Column() {
                    Text('今日美食，记录精彩')
                      .fontSize(24)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#333333')
                      .margin({ top: 24, bottom: 8 })
                    
                    Text('记录生活中的每一次美味体验')
                      .fontSize(14)
                      .fontColor('#666666')
                  }
                  .width('100%')
                  .alignItems(HorizontalAlign.Start)
                  .padding({ left: 20, right: 20 })
                  .margin({ bottom: 16 })
                  
                  // 预算卡片 - 高级玻璃态设计
                  Column() {
                    Row() {
                      Column() {
                        Text('本月消费')
                          .fontSize(14)
                          .fontColor('#FFFFFF')
                          .opacity(0.8)
                          .margin({ bottom: 8 })
                          
                        Row() {
                          Text(`${this.calculateTotalSpending()}`)
                            .fontSize(32)
                            .fontWeight(FontWeight.Bold)
                            .fontColor('#FFFFFF')
                            
                          Text('元')
                            .fontSize(16)
                            .fontWeight(FontWeight.Normal)
                            .fontColor('#FFFFFF')
                            .opacity(0.8)
                            .margin({ left: 4, bottom: 4 })
                        }
                        .alignItems(VerticalAlign.Bottom)
                      }
                      .alignItems(HorizontalAlign.Start)
                      
                      Blank()
                      
                      Stack() {
                        Circle()
                          .width(48)
                          .height(48)
                          .fill('rgba(255,255,255,0.3)')
                          
                        Image($r('app.media.tong_money'))
                          .width(24)
                          .height(24)
                          .fillColor('#FFFFFF')
                      }
                    }
                    .width('100%')
                    .padding({ left: 24, right: 24, top: 20, bottom: 20 })
                    
                    // 预算进度条
                    Column() {
                      Row() {
                        Text('预算管理')
                          .fontSize(16)
                          .fontWeight(FontWeight.Medium)
                          .fontColor('#FFFFFF')
                          
                        Blank()
                        
                        Image($r('app.media.ic_public_arrow_right_filled'))
                          .width(20)
                          .height(20)
                          .fillColor('#FFFFFF')
                      }
                      .width('100%')
                      .padding(16)
                    }
                    .width('100%')
                    .onClick(() => {
                      router.pushUrl({ url: 'pages/BudgetManagementPage' });
                    })
                  }
                  .width('90%')
                  .borderRadius(24)
                  .backgroundBlurStyle(BlurStyle.Thin)
                  .backgroundColor('rgba(255, 87, 34, 0.8)')
                  .shadow({ radius: 20, color: 'rgba(255, 87, 34, 0.3)', offsetX: 0, offsetY: 8 })
                  .margin({ top: 8, bottom: 24 })
                  
                  // 记录列表区域标题
                  Row() {
                    Text('近期记录')
                      .fontSize(18)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#333333')
                    
                    Blank()
                    
                    // Button() {
                    //   Row() {
                    //     Text('全部')
                    //       .fontSize(14)
                    //       .fontColor('#FF7043')
                    //
                    //     Image($r('app.media.ic_public_arrow_right_filled'))
                    //       .width(16)
                    //       .height(16)
                    //       .fillColor('#FF7043')
                    //   }
                    //   .alignItems(VerticalAlign.Center)
                    // }
                    // .backgroundColor('transparent')
                    // .onClick(() => {
                    //   promptAction.showToast({ message: '查看全部记录功能即将上线' });
                    // })
                  }
                  .width('100%')
                  .padding({ left: 20, right: 20 })
                  .margin({ bottom: 8 })
                  
                  // 添加下拉刷新记录列表 - 现代卡片设计
                  Refresh({ refreshing: this.isRefreshing }) {
                    if (this.savedRecords.length > 0) {
                      List() {
                        ForEach(this.savedRecords, (item: DetailFoodRecord | FoodRecord, index: number) => {
                          ListItem() {
                            Swiper() {
                              // 记录卡片 - 更现代简约的设计
                              Column() {
                                Row() {
                                  // 左侧日期显示
                                  Column() {
                                    // 提取日期中的日
                                    Column() {
                                      Text(this.extractDay(item.date))
                                        .fontSize(24)
                                        .fontWeight(FontWeight.Bold)
                                        .fontColor('#FF7043')
                                      
                                      // 提取日期中的月份
                                      Text(`${this.extractMonth(item.date)}月`)
                                        .fontSize(12)
                                        .fontColor('#999999')
                                    }
                                  }
                                  .alignItems(HorizontalAlign.Center)
                                  .width(50)
                                  .height(50)
                                  .borderRadius(12)
                                  .backgroundColor('rgba(255,112,67,0.1)')
                                  .padding(8)
                                  
                                  // 食物信息
                                  Column() {
                                    Text(item.food)
                                      .fontSize(16)
                                      .fontWeight(FontWeight.Medium)
                                      .fontColor('#333333')
                                      .maxLines(1)
                                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                                    
                                    // 标签显示
                                    Row() {
                                      if ((item as DetailFoodRecord).tags !== undefined &&
                                        (item as DetailFoodRecord).tags && 
                                        (item as DetailFoodRecord).tags.length > 0) {
                                        ForEach((item as DetailFoodRecord).tags.slice(0, 2), (tag: string) => {
                                          Text(tag)
                                            .fontSize(12)
                                            .fontColor('#FF7043')
                                            .backgroundColor('rgba(255,112,67,0.1)')
                                            .borderRadius(10)
                                            .padding({
                                              left: 8,
                                              right: 8,
                                              top: 2,
                                              bottom: 2
                                            })
                                            .margin({ right: 6 })
                                        })

                                        if ((item as DetailFoodRecord).tags.length > 2) {
                                          Text('...')
                                            .fontSize(12)
                                            .fontColor('#999999')
                                            .margin({ left: 4 })
                                        }
                                      }
                                    }
                                    .margin({ top: 4 })
                                  }
                                  .alignItems(HorizontalAlign.Start)
                                  .layoutWeight(1)
                                  .margin({ left: 12 })
                                  
                                  // 价格显示
                                  Column() {
                                    Text(`¥${item.price}`)
                                      .fontSize(18)
                                      .fontWeight(FontWeight.Bold)
                                      .fontColor('#FF7043')
                                  }
                                  .justifyContent(FlexAlign.Center)
                                }
                                .width('100%')
                                .padding({ top: 12, bottom: 12, left: 16, right: 16 })
                              }
                              .width('90%')
                              .borderRadius(16)
                              .backgroundColor('rgba(255,255,255,0.9)')
                              .shadow({ radius: 8, color: 'rgba(0,0,0,0.05)', offsetX: 0, offsetY: 2 })
                              .onClick(() => {
                                this.openRecordDetail(item, index);
                              })

                              // 删除按钮
                              Row() {
                                Image($r('app.media.ic_public_delete'))
                                  .width(24)
                                  .height(24)
                                  .fillColor('#FFFFFF')
                              }
                              .width('20%')
                              .height('100%')
                              .borderRadius(16)
                              .backgroundColor('#FF5252')
                              .justifyContent(FlexAlign.Center)
                              .onClick(() => {
                                let currentIndex = index;
                                promptAction.showDialog({
                                  title: '确认删除',
                                  message: `确定要删除"${item.food}"的记录吗？`,
                                  buttons: [
                                    {
                                      text: '取消',
                                      color: '#666'
                                    },
                                    {
                                      text: '确定',
                                      color: '#FF5252'
                                    }
                                  ]
                                }).then(result => {
                                  if (result.index === 1) {
                                    this.deleteRecord(currentIndex);
                                  }
                                });
                              })
                            }
                            .height(74)
                            .margin({ bottom: 12 })
                          }
                          .key('record-' + index + '-' + ((item as DetailFoodRecord).timestamp || item.date))
                        }, (item: DetailFoodRecord | FoodRecord, index: number) => {
                          return ((item as DetailFoodRecord).timestamp || item.date) + '-' + index;
                        })
                      }
                      .width('100%')
                      .listDirection(Axis.Vertical)
                      .alignListItem(ListItemAlign.Center)
                    } else {
                      // 无记录时显示
                      Column() {
                        Image($r('app.media.ic_public_add'))
                          .width(64)
                          .height(64)
                          .fillColor('#CCCCCC')
                          .margin({ bottom: 16 })
                          
                        Text('还没有记录')
                          .fontSize(16)
                          .fontColor('#999999')
                          
                        Text('点击下方"记账"开始记录吧')
                          .fontSize(14)
                          .fontColor('#CCCCCC')
                          .margin({ top: 8 })
                      }
                      .width('100%')
                      .justifyContent(FlexAlign.Center)
                      .padding({ top: 60, bottom: 60 })
                    }
                  }
                  .onRefreshing(() => {
                    this.isRefreshing = true;
                    this.loadRecords().then(() => {
                      setTimeout(() => {
                        this.isRefreshing = false;
                        promptAction.showToast({ message: '刷新成功', duration: 1500 });
                      }, 1000);
                    }).catch((err: Error) => {
                      console.error(`刷新失败: ${JSON.stringify(err)}`);
                      this.isRefreshing = false;
                      promptAction.showToast({ message: '刷新失败', duration: 1500 });
                    });
                  })
                  .layoutWeight(1)
                  .padding({ left: 20, right: 20 })
                  .width('100%')
                  .zIndex(2)
                  
                  // 在页面底部添加怪兽组件，仅在首页显示
                  if (this.currentIndex === 0 && this.monsterVisible) {
                    Column() {
                      MonsterComponent({ controller: this.monsterComponentController })
                        .width('100%')
                        .key(this.monsterComponentKey + '_bottom')
                    }
                    .width('100%')
                    .height(120)
                    .position({ x: 0, bottom: 65 })
                    .alignItems(HorizontalAlign.Center)
                    .zIndex(-1)
                    .opacity(0.9)
                  }
                }
                .width('100%')
                .height('100%')
              }
            }
            .width('100%')
            .height('100%')
          }
          .tabBar(this.TabBuilder("首页", 0, $r('app.media.ic_public_home')))

          TabContent() {
            RecordFoodPage()
          }
          .tabBar(this.TabBuilder("记账", 1, $r('app.media.ic_screenshot_penshape')))

          TabContent() {
            FunctionSelectPage()
          }
          .tabBar(this.TabBuilder("功能", 2, $r('app.media.ic_public_favorite')))

          TabContent() {
            Column() {
              StatisticsPage()
            }
            .width('100%')
            .height('100%')
          }
          .tabBar(this.TabBuilder("统计", 3, $r('app.media.tongji')))
        }
        .width('100%')
        .height('100%')
        .backgroundColor('transparent')
        .barHeight(60)
        .barMode(BarMode.Fixed)
        .barPosition(BarPosition.End)
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
        .onChange((index: number) => {
          this.currentIndex = index;
          if (index === 0) {
            this.monsterVisible = true;
          } else {
            this.monsterVisible = false;
          }
          this.monsterComponentKey = `monster_${Date.now()}`;
        })
        .zIndex(2)
      }
      .width('100%')
      .height('100%')
      .zIndex(1)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  SidebarMenuItem(title: string, icon: Resource, action: () => void) {
    Button() {
      Row() {
        Image(icon)
          .width(20)
          .height(20)
          .fillColor('#555555')
          .margin({ right: 16 })

        Text(title)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')

        Blank()

        Image($r('app.media.ic_public_arrow_right_filled'))
          .width(16)
          .height(16)
          .fillColor('#999999')
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 12, bottom: 12 })
    }
    .backgroundColor('transparent')
    .width('100%')
    .onClick(action)
  }

  @Builder
  TabBuilder(title: string, index: number, normalImg: Resource) {
    Column() {
      Image(normalImg)
        .width(24)
        .height(24)
        .fillColor(this.currentIndex === index ? '#FF7043' : '#AAAAAA')
      Text(title)
        .fontSize(12)
        .fontColor(this.currentIndex === index ? '#FF7043' : '#AAAAAA')
        .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
        .margin({ top: 2 })
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ top: 8, bottom: 8 })
    .onClick(() => {
      this.currentIndex = index;
      if (index === 0) {
        this.monsterVisible = true;
      } else {
        this.monsterVisible = false;
      }
      this.monsterComponentKey = `monster_${Date.now()}`;
    })
  }

  // 添加辅助方法提取日期的日和月
  private extractDay(dateStr: string): string {
    try {
      if (!dateStr) return '01';
      
      // 处理中文日期格式 "YYYY年MM月DD日"
      if (dateStr.includes('年') && dateStr.includes('月') && dateStr.includes('日')) {
        const matches = dateStr.match(/(\d{4})年(\d{1,2})月(\d{1,2})日/);
        if (matches && matches.length >= 4) {
          return matches[3].padStart(2, '0');
        }
      }
      
      // 处理斜杠格式 "YYYY/MM/DD"
      if (dateStr.includes('/')) {
      const dateParts = dateStr.split('/');
        return dateParts.length >= 3 ? dateParts[2].padStart(2, '0') : '01';
      } 
      
      // 处理连字符格式 "YYYY-MM-DD"
      if (dateStr.includes('-')) {
        const dateParts = dateStr.split('-');
        return dateParts.length >= 3 ? dateParts[2].padStart(2, '0') : '01';
      }
      
      // 最后尝试解析为Date对象
      const date = new Date(dateStr);
      if (!isNaN(date.getTime())) {
        return String(date.getDate()).padStart(2, '0');
      }
      
      console.info(`无法解析日期: ${dateStr}, 使用默认值01`);
      return '01';
    } catch (e) {
      console.error(`提取日期失败: ${JSON.stringify(e)}`);
      return '01';
    }
  }

  private extractMonth(dateStr: string): string {
    try {
      if (!dateStr) return '01';
      
      // 处理中文日期格式 "YYYY年MM月DD日"
      if (dateStr.includes('年') && dateStr.includes('月')) {
        const matches = dateStr.match(/(\d{4})年(\d{1,2})月/);
        if (matches && matches.length >= 3) {
          return matches[2].padStart(2, '0');
        }
      }
      
      // 处理斜杠格式 "YYYY/MM/DD"
      if (dateStr.includes('/')) {
      const dateParts = dateStr.split('/');
        return dateParts.length >= 2 ? dateParts[1].padStart(2, '0') : '01';
      }
      
      // 处理连字符格式 "YYYY-MM-DD"
      if (dateStr.includes('-')) {
        const dateParts = dateStr.split('-');
        return dateParts.length >= 2 ? dateParts[1].padStart(2, '0') : '01';
      }
      
      // 最后尝试解析为Date对象
      const date = new Date(dateStr);
      if (!isNaN(date.getTime())) {
        return String(date.getMonth() + 1).padStart(2, '0');
      }
      
      console.info(`无法解析月份: ${dateStr}, 使用默认值01`);
      return '01';
    } catch (e) {
      console.error(`提取月份失败: ${JSON.stringify(e)}`);
      return '01';
    }
  }
  
  // 获取预算百分比对应的颜色
  private getBudgetPercentageColor(): string {
    console.info(`获取预算颜色，当前百分比: ${this.budgetPercentage}%`);
    if (this.budgetPercentage < 70) return '#4CAF50'; // 绿色
    if (this.budgetPercentage < 90) return '#FFC107'; // 黄色
    return '#FF5252'; // 红色
  }
}
