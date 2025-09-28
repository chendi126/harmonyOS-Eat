import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import dataPreferences from '@ohos.data.preferences';
import { ColorUtils } from '../utils/ColorUtils';
import { FoodRecord } from './Index';
import common from '@ohos.app.ability.common';
import { DetailFoodRecord } from './record_food';



// 预算类别接口
interface BudgetCategory {
  id: string;
  name: string;
  budget: number;
  spent: number;
  icon: Resource;
  color: string;
}

// 定义周期选项的接口
interface PeriodOption {
  key: BudgetPeriod;
  text: string;
}


// 预算周期类型
enum BudgetPeriod {
  DAILY = 'daily',
  WEEKLY = 'weekly',
  MONTHLY = 'monthly'
}



@Entry
@Component
export struct BudgetManagementPage {
  @State monthlyBudget: number = 2000; // 月度预算
  @State weeklyBudget: number = 500; // 周度预算
  @State dailyBudget: number = 100; // 日度预算
  @State totalSpent: number = 0; // 总支出
  @State selectedPeriod: BudgetPeriod = BudgetPeriod.MONTHLY; // 默认为月度预算
  @State categories: BudgetCategory[] = [
    {
      id: 'meals',
      name: '三餐',
      budget: 1200,
      spent: 0,
      icon: $r('app.media.panzi'),
      color: '#FF7043'
    },
    {
      id: 'snacks',
      name: '零食',
      budget: 300,
      spent: 0,
      icon: $r('app.media.sharpicons_bread'),
      color: '#8BC34A'
    },
    {
      id: 'drinks',
      name: '饮料',
      budget: 200,
      spent: 0,
      icon: $r('app.media.sharpicons_drink'),
      color: '#03A9F4'
    },
    {
      id: 'others',
      name: '其他',
      budget: 300,
      spent: 0,
      icon: $r('app.media.ic_public_vibrate'),
      color: '#9C27B0'
    }
  ];
  @State records: Array<DetailFoodRecord | FoodRecord> = []; // 食物记录
  @State isLoading: boolean = false;
  @State dailySpending: number[] = [0, 0, 0, 0, 0, 0, 0]; // 一周每天的支出
  @State monthlyBudgetPercentage: number = 0; // 月度预算使用百分比
  @State refreshFlag: boolean = false; // 刷新标志
  @State editingBudget: boolean = false; // 是否正在编辑预算
  @State editingBudgetValue: string = ''; // 编辑中的预算值
  @State editingCategoryId: string = ''; // 正在编辑的类别ID
  @State editingCategoryBudget: string = ''; // 编辑中的类别预算值
  @State trendData: number[] = []; // 趋势数据
  @State trendLabels: string[] = []; // 趋势标签
  private prefs: dataPreferences.Preferences | null = null;
  private budgetPrefs: dataPreferences.Preferences | null = null; // 预算数据存储
  @State currentEditCategory: BudgetCategory | undefined = undefined;

  // 对话框控制变量
  @State categoryDialogShow: boolean = false;
  @State budgetDialogShow: boolean = false;
  @State detailDialogShow: boolean = false;

  aboutToAppear() {
    // 初始化数据
    this.initPreferences().then(() => {
      this.loadBudgetSettings();
      this.loadRecordsAndCalculateSpending();
    });

    // 检查路由参数，看是否需要强制刷新
    const params = router.getParams();
    if (params && (params as Record<string, boolean>).refresh === true) {
      console.info('检测到需要强制刷新预算数据');
      this.loadRecordsAndCalculateSpending();
    }

    // 监听AppStorage中的刷新标志
    AppStorage.SetOrCreate('budgetRefreshFlag', false);
  }

  // 初始化数据存储
  async initPreferences() {
    try {
      this.prefs = await dataPreferences.getPreferences(getContext(this) as common.UIAbilityContext, 'foodRecords');
      this.budgetPrefs = await dataPreferences.getPreferences(getContext(this) as common.UIAbilityContext, 'budgetSettings');
      
      // 初始化完成后立即更新预算百分比到AppStorage
      await this.updateBudgetPercentageForIndex();
    } catch (err) {
      console.error(`初始化数据存储失败: ${err instanceof Error ? err.message : String(err)}`);
    }
  }

  // 加载预算设置
  async loadBudgetSettings() {
    if (!this.budgetPrefs) return;

    try {
      // 加载各个周期的预算
      const monthlyBudget = await this.budgetPrefs.get('monthlyBudget', 2000);
      this.monthlyBudget = Number(monthlyBudget);
      
      const weeklyBudget = await this.budgetPrefs.get('weeklyBudget', 500);
      this.weeklyBudget = Number(weeklyBudget);
      
      const dailyBudget = await this.budgetPrefs.get('dailyBudget', 100);
      this.dailyBudget = Number(dailyBudget);

      // 加载周期设置
      const period = await this.budgetPrefs.get('budgetPeriod', BudgetPeriod.MONTHLY);
      this.selectedPeriod = period as BudgetPeriod;

      // 加载类别预算
      for (let category of this.categories) {
        const budget = await this.budgetPrefs.get(`category_${category.id}_budget`, category.budget);
        category.budget = Number(budget);
      }
    } catch (err) {
      console.error(`加载预算设置失败: ${err instanceof Error ? err.message : String(err)}`);
    }
  }

  // 保存预算设置
  async saveBudgetSettings() {
    if (!this.budgetPrefs) return;

    try {
      // 保存各个周期的预算
      await this.budgetPrefs.put('monthlyBudget', this.monthlyBudget);
      await this.budgetPrefs.put('weeklyBudget', this.weeklyBudget);
      await this.budgetPrefs.put('dailyBudget', this.dailyBudget);

      // 保存周期设置
      await this.budgetPrefs.put('budgetPeriod', this.selectedPeriod);

      // 保存类别预算
      for (let category of this.categories) {
        await this.budgetPrefs.put(`category_${category.id}_budget`, category.budget);
      }

      // 提交更改
      await this.budgetPrefs.flush();

      // 重新计算当前周期的预算使用百分比
      this.calculateBudgetPercentage();
      
      // 更新首页的月度预算百分比
      const monthlyPercentage = await this.updateBudgetPercentageForIndex();
      
      // 确保预算百分比和月度支出已正确保存到preferences
      await this.budgetPrefs.put('budgetPercentage', monthlyPercentage);
      
      // 获取当前月份的总支出
      const now = new Date();
      const currentMonth = now.getMonth();
      const currentYear = now.getFullYear();
      
      // 筛选本月记录
      const monthlyRecords = this.records.filter(record => {
        try {
          let recordDate = new Date(record.date);
          return recordDate.getFullYear() === currentYear &&
                 recordDate.getMonth() === currentMonth;
        } catch (e) {
          return false;
        }
      });
      
      // 计算月度总支出
      const monthlySpent = monthlyRecords.reduce((sum, record) => {
        return sum + parseFloat(record.price || '0');
      }, 0);
      
      // 保存月度支出
      await this.budgetPrefs.put('monthlySpent', monthlySpent);
      await this.budgetPrefs.flush();
      console.info(`保存预算设置时更新预算百分比和月度支出: ${monthlyPercentage}%, ${monthlySpent}元`);

      // 设置刷新标志，通知其他页面刷新数据
      AppStorage.SetOrCreate('refreshStatisticsFlag', true);
      AppStorage.SetOrCreate('lastRefreshTimestamp', new Date().getTime());

      promptAction.showToast({
        message: '预算设置已保存',
        duration: 2000
      });
    } catch (err) {
      console.error(`保存预算设置失败: ${err instanceof Error ? err.message : String(err)}`);
      promptAction.showToast({
        message: '保存预算设置失败',
        duration: 2000
      });
    }
  }

  onPageShow() {
    // 每次页面显示时刷新数据，确保与Index页面同步
    console.info('预算管理页面显示，刷新数据');
    this.loadRecordsAndCalculateSpending();

    // 重置刷新标志
    AppStorage.SetOrCreate('refreshStatisticsFlag', false);
  }

  async loadRecordsAndCalculateSpending() {
    this.isLoading = true;
    try {
      if (!this.prefs) {
        this.prefs = await dataPreferences.getPreferences(getContext(this) as common.UIAbilityContext, 'foodRecords');
      }

      // 加载记录数据
      await this.loadRecords();

      // 根据选择的周期过滤记录
      const filteredRecords = this.filterRecordsByPeriod();

      // 计算总支出
      this.totalSpent = filteredRecords.reduce((sum, record) => {
        return sum + parseFloat(record.price || '0');
      }, 0);

      // 计算当前周期的预算使用百分比
      this.calculateBudgetPercentage();

      // 根据记录的标签来分配支出到各个类别
      this.categorizeExpenses(filteredRecords);

      // 根据选择的周期计算趋势数据（日视图不需要趋势图）
      switch (this.selectedPeriod) {
        case BudgetPeriod.DAILY:
          // 日预算不需要趋势图
          this.trendData = [];
          this.trendLabels = [];
          break;
        case BudgetPeriod.WEEKLY:
          this.calculateDailySpending();
          break;
        case BudgetPeriod.MONTHLY:
          this.calculateWeeklySpending();
          break;
      }

      // 更新首页预算百分比
      await this.updateBudgetPercentageForIndex();
    } catch (err) {
      console.error(`加载记录失败: ${err instanceof Error ? err.message : String(err)}`);
      promptAction.showToast({
        message: '加载记录失败',
        duration: 2000
      });
    } finally {
      this.isLoading = false;
    }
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
                  console.error(`日期格式化失败: ${e instanceof Error ? e.message : String(e)}`);
                }
              }
              return simpleRecord;
            }
          } catch (e) {
            console.error(`解析记录失败: ${e instanceof Error ? e.message : String(e)}`);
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

      this.records = records as Array<DetailFoodRecord | FoodRecord>;
      console.info(`预算管理页面加载了 ${this.records.length} 条记录`);
    } catch (err) {
      console.error(`加载记录失败: ${err instanceof Error ? err.message : String(err)}`);
      promptAction.showToast({
        message: '加载记录失败',
        duration: 2000
      });
    }
  }

  // 根据选择的周期过滤记录
  filterRecordsByPeriod(): Array<DetailFoodRecord | FoodRecord> {
    const now = new Date();
    const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());

    return this.records.filter(record => {
      try {
        let recordDate: Date;

        if (typeof record.date === 'string') {
          // 处理各种日期格式
          if (record.date.includes('年') && record.date.includes('月') && record.date.includes('日')) {
            const matches = record.date.match(/(\d{4})年(\d{1,2})月(\d{1,2})日/);
            if (matches && matches.length >= 4) {
              recordDate = new Date(
                parseInt(matches[1]),
                parseInt(matches[2]) - 1,
                parseInt(matches[3])
              );
            } else {
              recordDate = new Date(record.date);
            }
          } else if (record.date.includes('/')) {
            const parts = record.date.split('/');
            if (parts.length >= 3) {
              recordDate = new Date(
                parseInt(parts[0]),
                parseInt(parts[1]) - 1,
                parseInt(parts[2])
              );
            } else {
              recordDate = new Date(record.date);
            }
          } else {
            recordDate = new Date(record.date);
          }
        } else {
          recordDate = new Date(record.date);
        }

        switch (this.selectedPeriod) {
          case BudgetPeriod.DAILY:
            // 今天的记录
            return recordDate.getFullYear() === today.getFullYear() &&
              recordDate.getMonth() === today.getMonth() &&
              recordDate.getDate() === today.getDate();

          case BudgetPeriod.WEEKLY:
            // 本周的记录（从周一开始）
            const dayOfWeek = today.getDay() || 7; // 将周日的0转换为7
            const mondayDate = new Date(today);
            mondayDate.setDate(today.getDate() - (dayOfWeek - 1));
            mondayDate.setHours(0, 0, 0, 0);
            return recordDate >= mondayDate;

          case BudgetPeriod.MONTHLY:
            // 本月的记录
            return recordDate.getFullYear() === today.getFullYear() &&
              recordDate.getMonth() === today.getMonth();

          default:
            return true;
        }
      } catch (e) {
        console.error(`过滤记录日期失败: ${e instanceof Error ? e.message : String(e)}`);
        return false;
      }
    });
  }

  // 根据记录的标签分类支出
  categorizeExpenses(records: Array<DetailFoodRecord | FoodRecord>) {
    // 重置所有类别的支出
    this.categories = this.categories.map<BudgetCategory>(category => {
      const updatedCategory: BudgetCategory = {
        id: category.id,
        name: category.name,
        budget: category.budget,
        spent: 0,
        icon: category.icon,
        color: category.color
      };
      return updatedCategory;
    });

    // 遍历记录，根据标签分配支出
    records.forEach(record => {
      const price = parseFloat(record.price || '0');

      // 检查是否为DetailFoodRecord类型并有标签
      const detailRecord = record as DetailFoodRecord;
      if (detailRecord.tags !== undefined && detailRecord.tags && detailRecord.tags.length > 0) {
        let categorized = false;

        // 根据标签匹配类别
        for (const tag of detailRecord.tags) {
          const lowerTag = tag.toLowerCase();

          if (lowerTag.includes('早餐') || lowerTag.includes('午餐') || lowerTag.includes('晚餐') ||
          lowerTag.includes('三餐') || lowerTag.includes('正餐')) {
            this.updateCategorySpent('meals', price);
            categorized = true;
            break;
          } else if (lowerTag.includes('零食') || lowerTag.includes('小吃') || lowerTag.includes('点心')) {
            this.updateCategorySpent('snacks', price);
            categorized = true;
            break;
          } else if (lowerTag.includes('饮料') || lowerTag.includes('咖啡') || lowerTag.includes('茶') ||
          lowerTag.includes('酒') || lowerTag.includes('甜点')) {
            this.updateCategorySpent('drinks', price);
            categorized = true;
            break;
          }
        }

        // 如果没有匹配到任何类别，归为"其他"
        if (!categorized) {
          this.updateCategorySpent('others', price);
        }
      } else {
        // 没有标签的记录，根据食物名称进行简单分类
        const foodName = record.food.toLowerCase();

        if (foodName.includes('饮料') || foodName.includes('咖啡') || foodName.includes('茶') ||
        foodName.includes('酒') || foodName.includes('甜点')) {
          this.updateCategorySpent('drinks', price);
        } else if (foodName.includes('零食') || foodName.includes('小吃') || foodName.includes('点心')) {
          this.updateCategorySpent('snacks', price);
        } else {
          // 默认归为三餐
          this.updateCategorySpent('meals', price);
        }
      }
    });
  }

  // 计算每小时支出数据（日视图）
  calculateHourlySpending() {
    // 初始化每小时支出数组 (0-23小时)
    const hourlySpending: number[] = Array(24).fill(0);
    this.trendLabels = Array<number>(24).fill(0).map<string>((_, i) => `${i}时`);

    // 获取今天的日期
    const today = new Date();
    today.setHours(0, 0, 0, 0);

    // 遍历所有记录
    this.records.forEach(record => {
      try {
        let recordDate: Date;
        let recordTimestamp: number = 0;

        // 处理不同格式的日期和时间
        if ((record as DetailFoodRecord).timestamp) {
          recordTimestamp = parseInt((record as DetailFoodRecord).timestamp);
          recordDate = new Date(recordTimestamp);
        } else if (typeof record.date === 'string') {
          recordDate = new Date(record.date);
        } else {
          recordDate = new Date(record.date);
        }

        // 检查记录是否是今天的
        if (recordDate.getFullYear() === today.getFullYear() &&
          recordDate.getMonth() === today.getMonth() &&
          recordDate.getDate() === today.getDate()) {

          const hour = recordDate.getHours();
          hourlySpending[hour] += parseFloat(record.price || '0');
        }
      } catch (e) {
        console.error(`处理记录日期失败: ${e instanceof Error ? e.message : String(e)}`);
      }
    });

    // 标准化数据以适应图表显示
    const maxSpending = Math.max(...hourlySpending, 1); // 避免除以零
    this.trendData = hourlySpending.map<number>(value => value / maxSpending);
  }

  // 计算每周支出数据（月视图）
  calculateWeeklySpending() {
    // 初始化每周支出数组(一个月最多有5周)
    const weeklySpending: number[] = Array(5).fill(0);
    this.trendLabels = ['第一周', '第二周', '第三周', '第四周', '第五周'];

    // 获取当前月份的第一天
    const now = new Date();
    const firstDayOfMonth = new Date(now.getFullYear(), now.getMonth(), 1);

    // 遍历所有记录
    this.records.forEach(record => {
      try {
        let recordDate: Date;

        if (typeof record.date === 'string') {
          recordDate = new Date(record.date);
        } else {
          recordDate = new Date(record.date);
        }

        // 检查记录是否在本月
        if (recordDate.getFullYear() === now.getFullYear() &&
          recordDate.getMonth() === now.getMonth()) {

          // 计算是本月的第几周
          const dayOfMonth = recordDate.getDate();
          const weekIndex = Math.floor((dayOfMonth - 1) / 7);

          if (weekIndex >= 0 && weekIndex < 5) {
            weeklySpending[weekIndex] += parseFloat(record.price || '0');
          }
        }
      } catch (e) {
        console.error(`处理记录日期失败: ${e instanceof Error ? e.message : String(e)}`);
      }
    });

    // 标准化数据以适应图表显示
    const maxSpending = Math.max(...weeklySpending, 1); // 避免除以零
    this.trendData = weeklySpending.map<number>(value => value / maxSpending);
  }

  // 更新类别支出
  updateCategorySpent(categoryId: string, amount: number) {
    const index = this.categories.findIndex(c => c.id === categoryId);
    if (index !== -1) {
      const category = this.categories[index];
      const updatedCategory: BudgetCategory = {
        id: category.id,
        name: category.name,
        budget: category.budget,
        spent: category.spent + amount,
        icon: category.icon,
        color: category.color
      };
      this.categories[index] = updatedCategory;
    }
  }

  // 计算每日支出数据（周视图）
  calculateDailySpending() {
    // 初始化每日支出数组
    const dailySpending: number[] = [0, 0, 0, 0, 0, 0, 0];
    this.trendLabels = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

    // 获取当前日期
    const today = new Date();
    const currentDay = today.getDay(); // 0 是周日，1-6 是周一到周六

    // 计算本周开始日期（周一）
    const startOfWeek = new Date(today);
    startOfWeek.setDate(today.getDate() - ((currentDay === 0 ? 7 : currentDay) - 1));
    startOfWeek.setHours(0, 0, 0, 0);

    // 遍历所有记录
    this.records.forEach(record => {
      try {
        let recordDate: Date;

        // 处理不同格式的日期
        if (typeof record.date === 'string') {
          if (record.date.includes('年') && record.date.includes('月') && record.date.includes('日')) {
            // 处理 "YYYY年MM月DD日" 格式
            const matches = record.date.match(/(\d{4})年(\d{1,2})月(\d{1,2})日/);
            if (matches && matches.length >= 4) {
              recordDate = new Date(
                parseInt(matches[1]),
                parseInt(matches[2]) - 1,
                parseInt(matches[3])
              );
            } else {
              recordDate = new Date(record.date);
            }
          } else if (record.date.includes('/')) {
            // 处理 "YYYY/MM/DD" 格式
            const parts = record.date.split('/');
            if (parts.length >= 3) {
              recordDate = new Date(
                parseInt(parts[0]),
                parseInt(parts[1]) - 1,
                parseInt(parts[2])
              );
            } else {
              recordDate = new Date(record.date);
            }
          } else {
            recordDate = new Date(record.date);
          }
        } else {
          recordDate = new Date(record.date);
        }

        // 检查记录是否在本周
        if (recordDate >= startOfWeek) {
          const dayOfWeek = recordDate.getDay(); // 0 是周日，1-6 是周一到周六
          const dayIndex = dayOfWeek === 0 ? 6 : dayOfWeek - 1; // 转换为数组索引（0 是周一，6 是周日）
          dailySpending[dayIndex] += parseFloat(record.price || '0');
        }
      } catch (e) {
        console.error(`处理记录日期失败: ${e instanceof Error ? e.message : String(e)}`);
      }
    });

    // 保存原始数据用于显示
    this.dailySpending = [...dailySpending];

    // 标准化数据以适应图表显示
    const maxSpending = Math.max(...dailySpending, 1); // 避免除以零
    this.trendData = dailySpending.map<number>(value => value / maxSpending);
  }



  // 计算当前周期的预算使用百分比
  calculateBudgetPercentage() {
    try {
      // 根据当前选择的周期计算预算百分比
      switch (this.selectedPeriod) {
        case BudgetPeriod.DAILY:
          this.monthlyBudgetPercentage = Math.min((this.totalSpent / this.dailyBudget) * 100, 100);
          break;
        case BudgetPeriod.WEEKLY:
          this.monthlyBudgetPercentage = Math.min((this.totalSpent / this.weeklyBudget) * 100, 100);
          break;
        case BudgetPeriod.MONTHLY:
          this.monthlyBudgetPercentage = Math.min((this.totalSpent / this.monthlyBudget) * 100, 100);
          break;
      }
    } catch (err) {
      console.error(`计算预算百分比失败: ${err instanceof Error ? err.message : String(err)}`);
    }
  }

  // 专门计算月度预算百分比，用于更新首页
  async updateBudgetPercentageForIndex(): Promise<number> {
    try {
      if (!this.prefs) return 0;
      
      console.info('开始更新首页预算数据');
      
      // 获取当前月份
      const now = new Date();
      const currentMonth = now.getMonth();
      const currentYear = now.getFullYear();
      
      // 加载记录数据（如果尚未加载）
      if (this.records.length === 0) {
        await this.loadRecords();
      }

      // 筛选本月记录
      const monthlyRecords = this.records.filter(record => {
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
          console.error(`过滤月度记录失败: ${e instanceof Error ? e.message : String(e)}`);
          return false;
        }
      });

      // 计算月度总支出
      const monthlySpent = monthlyRecords.reduce((sum, record) => {
        return sum + parseFloat(record.price || '0');
      }, 0);

      // 计算月度预算使用百分比
      const monthlyPercentage = Math.min((monthlySpent / this.monthlyBudget) * 100, 100);
      
      console.info(`计算月度预算百分比: 支出 ${monthlySpent}，预算 ${this.monthlyBudget}，百分比 ${monthlyPercentage}%`);

      // 更新AppStorage中的预算百分比，供Index页面使用
      AppStorage.SetOrCreate('budgetPercentage', monthlyPercentage);
      console.info(`已更新首页月度预算进度条: ${monthlyPercentage}%`);
      
      // 保存预算数据到preferences，确保Index页面可以直接获取
      if (this.budgetPrefs) {
        // 保存月度预算
        await this.budgetPrefs.put('monthlyBudget', this.monthlyBudget);
        
        // 保存月度支出
        await this.budgetPrefs.put('monthlySpent', monthlySpent);
        
        // 保存预算百分比
        await this.budgetPrefs.put('budgetPercentage', monthlyPercentage);
        
        await this.budgetPrefs.flush();
        console.info(`已保存预算数据到preferences: 预算 ${this.monthlyBudget}元, 支出 ${monthlySpent}元, 百分比 ${monthlyPercentage}%`);
      }
      
      return monthlyPercentage;
    } catch (err) {
      console.error(`计算月度预算百分比失败: ${err instanceof Error ? err.message : String(err)}`);
      return 0;
    }
  }

  // 准备预算编辑数据
  prepareBudgetEditData() {
    // 根据当前选择的周期设置编辑值
    switch (this.selectedPeriod) {
      case BudgetPeriod.DAILY:
        this.editingBudgetValue = this.dailyBudget.toString();
        break;
      case BudgetPeriod.WEEKLY:
        this.editingBudgetValue = this.weeklyBudget.toString();
        break;
      case BudgetPeriod.MONTHLY:
        this.editingBudgetValue = this.monthlyBudget.toString();
        break;
    }
    this.editingBudget = true;
  }

  // 显示类别预算编辑对话框
  showCategoryBudgetEditDialog(category: BudgetCategory) {
    this.editingCategoryId = category.id;
    this.editingCategoryBudget = category.budget.toString();
    this.currentEditCategory = category;
    this.categoryDialogShow = true;
  }

  // 获取预算周期的文本表示
  getPeriodText(): string {
    switch(this.selectedPeriod) {
      case BudgetPeriod.DAILY: return '今日';
      case BudgetPeriod.WEEKLY: return '本周';
      case BudgetPeriod.MONTHLY: return '本月';
      default: return '本月';
    }
  }

  // 获取趋势图标
  getTrendTitle(): string {
    switch(this.selectedPeriod) {
      case BudgetPeriod.DAILY: return '今日消费趋势（按小时）';
      case BudgetPeriod.WEEKLY: return '本周消费趋势（按天）';
      case BudgetPeriod.MONTHLY: return '本月消费趋势（按周）';
      default: return '消费趋势';
    }
  }

  // 计算平均每日支出
  getAverageDailySpending(): number {
    switch(this.selectedPeriod) {
      case BudgetPeriod.DAILY:
        return this.totalSpent;
      case BudgetPeriod.WEEKLY:
        // 计算本周已过天数
        const now = new Date();
        const dayOfWeek = now.getDay() || 7; // 将周日的0转换为7
        return this.totalSpent / Math.min(dayOfWeek, 7);
      case BudgetPeriod.MONTHLY:
        // 计算本月已过天数
        const today = new Date();
        const dayOfMonth = today.getDate();
        return this.totalSpent / dayOfMonth;
      default:
        return 0;
    }
  }

  // 获取最高支出
  getMaxSpending(): number {
    switch(this.selectedPeriod) {
      case BudgetPeriod.DAILY:
        // 找出一天中消费最高的小时
        const hourlySpending: number[] = Array(24).fill(0);
        this.records.forEach(record => {
          try {
            if ((record as DetailFoodRecord).timestamp) {
              const date = new Date(parseInt((record as DetailFoodRecord).timestamp));
              const hour = date.getHours();
              hourlySpending[hour] += parseFloat(record.price || '0');
            }
          } catch (e) {
            console.error(`处理记录时间失败: ${e instanceof Error ? e.message : String(e)}`);
          }
        });
        return Math.max(...hourlySpending);

      case BudgetPeriod.WEEKLY:
        // 返回本周消费最高的一周
        return Math.max(...this.dailySpending, 0);

      case BudgetPeriod.MONTHLY:
        // 返回本月消费最高的一周
        const weeklySpending: number[] = Array(5).fill(0);
        this.records.forEach(record => {
          try {
            let recordDate = new Date(record.date);
            const now = new Date();
            if (recordDate.getFullYear() === now.getFullYear() &&
              recordDate.getMonth() === now.getMonth()) {
              const dayOfMonth = recordDate.getDate();
              const weekIndex = Math.floor((dayOfMonth - 1) / 7);
              if (weekIndex >= 0 && weekIndex < 5) {
                weeklySpending[weekIndex] += parseFloat(record.price || '0');
              }
            }
          } catch (e) {
            console.error(`处理记录日期失败: ${e instanceof Error ? e.message : String(e)}`);
          }
        });
        return Math.max(...weeklySpending);

      default:
        return 0;
    }
  }

  // 计算预算使用百分比
  calculatePercentage(spent: number, budget: number): number {
    if (budget <= 0) return 0;
    const percentage = (spent / budget) * 100;
    return Math.min(percentage, 100); // 确保不超过100%
  }

  // 获取百分比对应的颜色
  getPercentageColor(percentage: number): string {
    return ColorUtils.getBudgetColor(percentage);
  }

  // 获取当前周期的预算
  getCurrentBudget(): number {
    switch (this.selectedPeriod) {
      case BudgetPeriod.DAILY:
        return this.dailyBudget;
      case BudgetPeriod.WEEKLY:
        return this.weeklyBudget;
      case BudgetPeriod.MONTHLY:
        return this.monthlyBudget;
      default:
        return this.monthlyBudget;
    }
  }

  build() {
    Stack() {
      Column() {
        // 顶部导航栏
        Row() {
          Button() {
            Image($r('app.media.ic_public_back'))
              .width(24)
              .height(24)
              .fillColor('#333')
          }
          .backgroundColor('transparent')
          .width(36)
          .height(36)
          .onClick(() => {
            // 返回首页时添加标志，表示从预算页面返回
            router.back({ url: 'pages/Index', params: { fromBudget: true } });
          })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })

        Scroll() {
          Column() {
            // 总预算卡片 - 重新设计为更现代的样式
            Column() {
              // 预算周期选择栏 - 移到卡片内部
              Row() {
                ForEach([
                  { key: BudgetPeriod.DAILY, text: '今日' },
                  { key: BudgetPeriod.WEEKLY, text: '本周' },
                  { key: BudgetPeriod.MONTHLY, text: '本月' }
                ] as PeriodOption[], (item: PeriodOption) => {
                  Column() {
                    Text(item.text)
                      .fontSize(14)
                      .fontWeight(this.selectedPeriod === item.key ? FontWeight.Bold : FontWeight.Normal)
                      .fontColor(this.selectedPeriod === item.key ? ColorUtils.ACCENT_COLOR : '#666')

                    // 选中标记
                    if (this.selectedPeriod === item.key) {
                      Row()
                        .width(16)
                        .height(3)
                        .borderRadius(1.5)
                        .backgroundColor(ColorUtils.ACCENT_COLOR)
                        .margin({ top: 4 })
                    } else {
                      Row()
                        .width(16)
                        .height(3)
                        .opacity(0)
                        .margin({ top: 4 })
                    }
                  }
                  .onClick(() => {
                    // 更新选择的周期
                    this.selectedPeriod = item.key;
                    // 重新加载数据并计算
                    this.loadRecordsAndCalculateSpending();
                  })
                  .margin({ right: 24 })
                })
              }
              .width('100%')
              .justifyContent(FlexAlign.Start)
              .margin({ bottom: 16 })

              Row() {
                Column() {
                  Text(`${this.getPeriodText()}总预算`)
                    .fontSize(14)
                    .fontColor('#666')
                    .margin({ bottom: 4 })

                  Row() {
                    Text(`¥${this.getCurrentBudget().toFixed(2)}`)
                      .fontSize(28)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#333')

                    Button() {
                      Image($r('app.media.ic_public_touch'))
                        .width(16)
                        .height(16)
                        .fillColor('#666')
                    }
                    .backgroundColor('transparent')
                    .width(28)
                    .height(28)
                    .margin({ left: 4 })
                    .onClick(() => {
                      this.prepareBudgetEditData();
                      this.budgetDialogShow = true;
                    })
                  }
                }

                Blank()

                Column() {
                  Text('已用金额')
                    .fontSize(14)
                    .fontColor('#666')
                    .margin({ bottom: 4 })

                  Text(`¥${this.totalSpent.toFixed(2)}`)
                    .fontSize(28)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.totalSpent > this.getCurrentBudget() ? '#FF5252' : '#333')
                }
              }
              .width('100%')
              .margin({ bottom: 16 })

              // 进度条
              Column() {
                Row() {
                  Text('预算使用进度')
                    .fontSize(14)
                    .fontColor('#666')

                  Blank()

                  Text(`${Math.round(this.monthlyBudgetPercentage)}%`)
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.getPercentageColor(this.monthlyBudgetPercentage))
                }
                .width('100%')
                .margin({ bottom: 8 })

                Stack() {
                  // 进度条背景
                  Row()
                    .width('100%')
                    .height(10)
                    .borderRadius(5)
                    .backgroundColor('#F0F0F0')

                  // 进度条前景
                  Row()
                    .width(`${this.monthlyBudgetPercentage}%`)
                    .height(10)
                    .borderRadius(5)
                    .backgroundColor(this.getPercentageColor(this.monthlyBudgetPercentage))
                }
                .width('100%')
              }
              .width('100%')

              // 剩余预算信息
              Row() {
                Column() {
                  Text('剩余预算')
                    .fontSize(14)
                    .fontColor('#666')
                    .margin({ bottom: 4 })

                  Text(`¥${(this.getCurrentBudget() - this.totalSpent).toFixed(2)}`)
                    .fontSize(20)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.totalSpent > this.getCurrentBudget() ? '#FF5252' : '#4CAF50')
                }

                Blank()

                Column() {
                  Text('每日平均')
                    .fontSize(14)
                    .fontColor('#666')
                    .margin({ bottom: 4 })

                  Text(`¥${this.getAverageDailySpending().toFixed(2)}`)
                    .fontSize(20)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#333')
                }
              }
              .width('100%')
              .margin({ top: 16 })
            }
            .width('100%')
            .padding(ColorUtils.PADDING_LG)
            .borderRadius(ColorUtils.BORDER_RADIUS_MD)
            .backgroundColor(ColorUtils.BG_CARD)
            .shadow(ColorUtils.CARD_SHADOW)
            .margin({ top: ColorUtils.MARGIN_SM, bottom: ColorUtils.MARGIN_MD })

            // 类别预算卡片 - 重新设计为更现代的样式
            Column() {
              Row() {
                Text('分类预算')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#333')
              }
              .width('100%')
              .margin({ bottom: 16 })

              // 类别列表 - 改为网格布局
              Grid() {
                ForEach(this.categories, (category: BudgetCategory) => {
                  GridItem() {
                    Column() {
                      // 图标和名称
                      Row() {
                        Row() {
                          Image(category.icon)
                            .width(24)
                            .height(24)
                            .fillColor('#FFFFFF')
                        }
                        .width(40)
                        .height(40)
                        .borderRadius(20)
                        .backgroundColor(category.color)
                        .justifyContent(FlexAlign.Center)

                        Column() {
                          Text(category.name)
                            .fontSize(16)
                            .fontWeight(FontWeight.Medium)
                            .fontColor('#333')

                          Text(`¥${category.spent.toFixed(0)}/${category.budget.toFixed(0)}`)
                            .fontSize(12)
                            .fontColor('#666')
                            .margin({ top: 2 })
                        }
                        .alignItems(HorizontalAlign.Start)
                        .margin({ left: 12 })
                      }
                      .width('100%')
                      .margin({ bottom: 8 })

                      // 进度条
                      Stack() {
                        // 进度条背景
                        Row()
                          .width('100%')
                          .height(6)
                          .borderRadius(3)
                          .backgroundColor('#F0F0F0')

                        // 进度条前景
                        Row()
                          .width(`${this.calculatePercentage(category.spent, category.budget)}%`)
                          .height(6)
                          .borderRadius(3)
                          .backgroundColor(this.getPercentageColor(this.calculatePercentage(category.spent, category.budget)))
                      }
                      .width('100%')

                      // 百分比
                      Text(`${Math.round(this.calculatePercentage(category.spent, category.budget))}%`)
                        .fontSize(12)
                        .fontColor(this.getPercentageColor(this.calculatePercentage(category.spent, category.budget)))
                        .margin({ top: 4 })
                        .textAlign(TextAlign.End)
                        .width('100%')
                    }
                    .padding(12)
                    .borderRadius(12)
                    .backgroundColor('#F9F9F9')
                    .onClick(() => {
                      this.currentEditCategory = category;
                      this.editingCategoryId = category.id;
                      this.detailDialogShow = true;
                    })
                  }
                })
              }
              .columnsTemplate('1fr 1fr')
              .columnsGap(12)
              .rowsGap(12)
            }
            .width('100%')
            .padding(ColorUtils.PADDING_LG)
            .borderRadius(ColorUtils.BORDER_RADIUS_MD)
            .backgroundColor(ColorUtils.BG_CARD)
            .shadow(ColorUtils.CARD_SHADOW)
            .margin({ bottom: ColorUtils.MARGIN_MD })

            // 支出趋势卡片 - 只在周和月视图显示
            Column() {
              Row() {
                Text('支出趋势')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#333')

                Blank()

                // 趋势图标题
                Text(this.getTrendTitle())
                  .fontSize(14)
                  .fontColor('#666')
              }
              .width('100%')
              .margin({ bottom: 16 })

              // 日视图不显示趋势图
              if (this.selectedPeriod !== BudgetPeriod.DAILY) {
                // 趋势图表 - 改进样式
                Column() {
                  // 柱状图
                  Row() {
                    ForEach(this.trendData, (height: number, index: number) => {
                      Column() {
                        Column()
                          .width(24)
                          .height(140 * height)
                          .backgroundColor(height > 0.7 ?
                            `rgba(255, 82, 82, ${0.5 + height * 0.5})` :
                            `rgba(33, 150, 243, ${0.5 + height * 0.5})`)
                          .borderRadius({ topLeft: 4, topRight: 4 })

                        // 显示实际金额
                        if (this.selectedPeriod === BudgetPeriod.WEEKLY && this.dailySpending && this.dailySpending[index]) {
                          Text(`¥${this.dailySpending[index].toFixed(0)}`)
                            .fontSize(10)
                            .fontColor('#666')
                            .margin({ top: 2, bottom: 2 })
                        }

                        Text(this.trendLabels[index] || '')
                          .fontSize(12)
                          .fontColor('#666')
                          .margin({ top: 2 })
                          .textAlign(TextAlign.Center)
                          .maxLines(1)
                          .width(40)
                      }
                      .alignItems(HorizontalAlign.Center)
                      .layoutWeight(1)
                    })
                  }
                  .width('100%')
                  .height(180)
                  .alignItems(VerticalAlign.Bottom)
                }
                .width('100%')
                .backgroundColor('rgba(255,255,255,0.7)')
                .borderRadius(ColorUtils.BORDER_RADIUS_SM)
                .padding(ColorUtils.PADDING_MD)
              } else {
                // 日视图显示简单统计
                Column() {
                  Text('日视图无需趋势图')
                    .fontSize(16)
                    .fontColor('#666')
                    .margin({ bottom: 8 })

                  Text('当日预算使用情况')
                    .fontSize(14)
                    .fontColor('#999')
                }
                .width('100%')
                .height(100)
                .backgroundColor('rgba(255,255,255,0.7)')
                .borderRadius(ColorUtils.BORDER_RADIUS_SM)
                .padding(ColorUtils.PADDING_MD)
                .justifyContent(FlexAlign.Center)
                .alignItems(HorizontalAlign.Center)
              }

              Row() {
                // 统计信息
                Column() {
                  Row() {
                    Text('平均每日')
                      .fontSize(12)
                      .fontColor('#666')

                    Text(`¥${this.getAverageDailySpending().toFixed(2)}`)
                      .fontSize(16)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#333')
                      .margin({ left: 8 })
                  }
                  .margin({ bottom: 4 })

                  Row() {
                    Text('最高支出')
                      .fontSize(12)
                      .fontColor('#666')

                    Text(`¥${this.getMaxSpending().toFixed(2)}`)
                      .fontSize(16)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#FF5252')
                      .margin({ left: 8 })
                  }
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Button('查看详细报告')
                  .fontSize(ColorUtils.FONT_SIZE_SM)
                  .fontColor(ColorUtils.TEXT_LIGHT)
                  .backgroundColor(ColorUtils.PRIMARY)
                  .borderRadius(ColorUtils.BORDER_RADIUS_MD)
                  .height(40)
                  .padding({ left: ColorUtils.PADDING_MD, right: ColorUtils.PADDING_MD })
                  .shadow(ColorUtils.BUTTON_SHADOW)
                  .onClick(() => {
                    router.pushUrl({ url: 'pages/StatisticsPage' });
                  })
              }
              .width('100%')
              .margin({ top: 16 })
            }
            .width('100%')
            .padding(ColorUtils.PADDING_LG)
            .borderRadius(ColorUtils.BORDER_RADIUS_MD)
            .backgroundColor(ColorUtils.BG_CARD)
            .shadow(ColorUtils.CARD_SHADOW)
            .margin({ bottom: ColorUtils.MARGIN_MD })


          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 20 })
        }
        .scrollBar(BarState.Auto)
        .scrollBarColor(ColorUtils.ACCENT_COLOR)
        .scrollBarWidth(4)
        .edgeEffect(EdgeEffect.Spring)
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(ColorUtils.BG_PAGE)

      // 弹窗背景遮罩
      if (this.categoryDialogShow || this.budgetDialogShow || (this.detailDialogShow && this.currentEditCategory)) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('#000000')
          .opacity(0.5)
          .onClick(() => {
            this.categoryDialogShow = false;
            this.budgetDialogShow = false;
            this.detailDialogShow = false;
          })
      }

      // 类别预算编辑对话框
      if (this.categoryDialogShow) {
        Column() {
          this.CategoryBudgetEditDialog()
        }
        .width('90%')
        .borderRadius(ColorUtils.BORDER_RADIUS_MD)
        .backgroundColor(ColorUtils.BG_CARD)
        .padding(ColorUtils.PADDING_LG)
        .shadow(ColorUtils.CARD_SHADOW)
      }

      // 总预算编辑对话框
      if (this.budgetDialogShow) {
        Column() {
          this.TotalBudgetEditDialog()
        }
        .width('90%')
        .borderRadius(ColorUtils.BORDER_RADIUS_MD)
        .backgroundColor(ColorUtils.BG_CARD)
        .padding(ColorUtils.PADDING_LG)
        .shadow(ColorUtils.CARD_SHADOW)
      }

      // 类别详情对话框
      if (this.detailDialogShow && this.currentEditCategory) {
        Column() {
          this.CategoryDetailDialog(this.currentEditCategory)
        }
        .width('90%')
        .borderRadius(ColorUtils.BORDER_RADIUS_MD)
        .backgroundColor(ColorUtils.BG_CARD)
        .padding(ColorUtils.PADDING_LG)
        .shadow(ColorUtils.CARD_SHADOW)
      }
    }
  }

  @Builder
  CategoryBudgetEditDialog() {
    Column() {
      Text('编辑类别预算')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 })

      // 显示正在编辑的类别
      if (this.currentEditCategory) {
        Row() {
          Image(this.currentEditCategory.icon)
            .width(24)
            .height(24)
            .fillColor('#FFFFFF')
            .margin({ right: 8 })

          Text(this.currentEditCategory.name)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
        }
        .width('100%')
        .padding(12)
        .borderRadius(8)
        .backgroundColor(this.currentEditCategory.color)
        .margin({ bottom: 16 })
      }

      TextInput({ text: this.editingCategoryBudget, placeholder: '请输入预算金额' })
        .type(InputType.Number)
        .width('100%')
        .height(48)
        .fontSize(ColorUtils.FONT_SIZE_MD)
        .backgroundColor('#F5F5F5')
        .borderRadius(ColorUtils.BORDER_RADIUS_SM)
        .margin({ bottom: ColorUtils.MARGIN_MD })
        .onChange((value: string) => {
          this.editingCategoryBudget = value;
        })

      Row() {
        Button('取消')
          .fontSize(ColorUtils.FONT_SIZE_MD)
          .fontColor(ColorUtils.TEXT_SECONDARY)
          .backgroundColor('#F0F0F0')
          .borderRadius(ColorUtils.BORDER_RADIUS_SM)
          .width('48%')
          .height(40)
          .onClick(() => {
            // 关闭对话框
            this.categoryDialogShow = false;
          })

        Button('确定')
          .fontSize(ColorUtils.FONT_SIZE_MD)
          .fontColor(ColorUtils.TEXT_LIGHT)
          .backgroundColor(ColorUtils.PRIMARY)
          .borderRadius(ColorUtils.BORDER_RADIUS_SM)
          .width('48%')
          .height(40)
          .shadow(ColorUtils.BUTTON_SHADOW)
          .onClick(() => {
            // 更新类别预算
            const value = parseFloat(this.editingCategoryBudget);
            if (!isNaN(value) && value >= 0) {
              const index = this.categories.findIndex(c => c.id === this.editingCategoryId);
              if (index !== -1) {
                this.categories[index].budget = value;

                // 保存预算设置
                this.saveBudgetSettings();

                // 重新计算百分比
                this.loadRecordsAndCalculateSpending();

                promptAction.showToast({ message: '预算已更新' });
              }
            } else {
              promptAction.showToast({ message: '请输入有效的预算金额' });
            }
            // 关闭对话框
            this.categoryDialogShow = false;
          })
      }
      .justifyContent(FlexAlign.SpaceBetween)
      .width('100%')
    }
  }

  @Builder
  TotalBudgetEditDialog() {
    Column() {
      Text(`编辑${this.getPeriodText()}预算`)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 })

      Text(`当前${this.getPeriodText()}预算¥${this.getCurrentBudget()}`)
        .fontSize(16)
        .fontColor('#666')
        .margin({ bottom: 16 })

      TextInput({ text: this.editingBudgetValue, placeholder: '请输入预算金额' })
        .type(InputType.Number)
        .width('100%')
        .height(48)
        .fontSize(ColorUtils.FONT_SIZE_MD)
        .backgroundColor('#F5F5F5')
        .borderRadius(ColorUtils.BORDER_RADIUS_SM)
        .margin({ bottom: ColorUtils.MARGIN_MD })
        .onChange((value: string) => {
          this.editingBudgetValue = value;
        })

      Row() {
        Button('取消')
          .fontSize(ColorUtils.FONT_SIZE_MD)
          .fontColor(ColorUtils.TEXT_SECONDARY)
          .backgroundColor('#F0F0F0')
          .borderRadius(ColorUtils.BORDER_RADIUS_SM)
          .width('48%')
          .height(40)
          .onClick(() => {
            // 关闭对话框
            this.budgetDialogShow = false;
          })

        Button('确定')
          .fontSize(ColorUtils.FONT_SIZE_MD)
          .fontColor(ColorUtils.TEXT_LIGHT)
          .backgroundColor(ColorUtils.PRIMARY)
          .borderRadius(ColorUtils.BORDER_RADIUS_SM)
          .width('48%')
          .height(40)
          .shadow(ColorUtils.BUTTON_SHADOW)
          .onClick(() => {
            // 更新对应周期的预算
            const value = parseFloat(this.editingBudgetValue);
            if (!isNaN(value) && value >= 0) {
              // 根据当前选择的周期更新对应的预算
              switch (this.selectedPeriod) {
                case BudgetPeriod.DAILY:
                  this.dailyBudget = value;
                  break;
                case BudgetPeriod.WEEKLY:
                  this.weeklyBudget = value;
                  break;
                case BudgetPeriod.MONTHLY:
                  this.monthlyBudget = value;
                  break;
              }

              // 保存预算设置
              this.saveBudgetSettings();

              // 重新计算百分比
              this.calculateBudgetPercentage();

              promptAction.showToast({ message: `${this.getPeriodText()}预算已更新` });
            } else {
              promptAction.showToast({ message: '请输入有效的预算金额' });
            }
            // 关闭对话框
            this.budgetDialogShow = false;
          })
      }
      .justifyContent(FlexAlign.SpaceBetween)
      .width('100%')
    }
  }

  @Builder
  CategoryDetailDialog(category: BudgetCategory) {
    Column() {
      Text(`${category.name}预算详情`)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 })

      // 类别图标和颜色
      Row() {
        Image(category.icon)
          .width(36)
          .height(36)
          .fillColor('#FFFFFF')
      }
      .width(72)
      .height(72)
      .borderRadius(36)
      .backgroundColor(category.color)
      .justifyContent(FlexAlign.Center)
      .margin({ bottom: 16 })

      // 预算信息
      Column() {
        this.DetailItem('预算金额:', `¥${category.budget.toFixed(2)}`)
        this.DetailItem('已用金额:', `¥${category.spent.toFixed(2)}`)
        this.DetailItem('剩余金额:', `¥${(category.budget - category.spent).toFixed(2)}`)
        this.DetailItem('使用比例:', `${Math.round(this.calculatePercentage(category.spent, category.budget))}%`)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .margin({ bottom: 20 })

      // 进度条
      Stack() {
        // 进度条背景
        Row()
          .width('100%')
          .height(8)
          .borderRadius(4)
          .backgroundColor('#F0F0F0')

        // 进度条前景
        Row()
          .width(`${this.calculatePercentage(category.spent, category.budget)}%`)
          .height(8)
          .borderRadius(4)
          .backgroundColor(this.getPercentageColor(this.calculatePercentage(category.spent, category.budget)))
      }
      .width('100%')
      .margin({ bottom: 20 })

      Row() {
        Button('关闭')
          .fontSize(16)
          .fontColor('#666666')
          .backgroundColor('#F0F0F0')
          .borderRadius(8)
          .width('48%')
          .height(40)
          .onClick(() => {
            // 关闭对话框
            this.detailDialogShow = false;
          })

        Button('编辑预算')
          .fontSize(16)
          .fontColor('#FFFFFF')
          .backgroundColor(ColorUtils.ACCENT_COLOR)
          .borderRadius(8)
          .width('48%')
          .height(40)
          .onClick(() => {
            // 关闭对话框
            this.detailDialogShow = false;
            this.showCategoryBudgetEditDialog(category);
          })
      }
      .justifyContent(FlexAlign.SpaceBetween)
      .width('100%')
    }
  }

  @Builder
  DetailItem(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(16)
        .fontColor('#666')
        .width('40%')

      Text(value)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#333')
        .width('60%')
    }
    .width('100%')
    .margin({ bottom: 8 })
  }
}
