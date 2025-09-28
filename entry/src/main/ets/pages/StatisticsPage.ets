import router from '@ohos.router';
import dataPreferences from '@ohos.data.preferences';
import promptAction from '@ohos.promptAction';
import common from '@ohos.app.ability.common';
import { DetailFoodRecord } from './record_food';
import AppStorage from '@ohos.app.ability.common';
import { systemShare } from '@kit.ShareKit';
import { uniformTypeDescriptor as utd } from '@kit.ArkData';
//import { RefreshController } from '@ohos.refresh';

// 定义标签统计接口
interface TagStat {
  tag: string;
  count: number;
  amount: number;
}

// 标签统计详情接口（用于Map中存储）
interface TagStatInfo {
  count: number;
  amount: number;
}

// 定义图表数据接口
interface ChartItem {
  date: string;
  amount: number;
}

// 定义支出排行榜接口
interface ExpenseItem {
  food: string;
  amount: number;
}

@Entry
@Component
export struct StatisticsPage {
  @StorageLink('refreshStatisticsFlag') refreshFlag: boolean = false;
  @StorageLink('lastRefreshTimestamp') lastRefreshTime: number = 0;
  
  // 下拉刷新控制
  @State isRefreshing: boolean = false;
  
  // 统计数据
  @State totalExpense: number = 0; // 总支出
  @State recordCount: number = 0; // 记录数
  @State avgExpense: number = 0; // 平均每次消费
  @State monthlyExpense: number = 0; // 本月支出
  @State todayExpense: number = 0; // 今日支出
  
  // 标签统计
  @State tagStats: TagStat[] = [];
  
  // 消费记录列表
  @State records: DetailFoodRecord[] = [];
  
  // 时间范围筛选
  @State selectedRange: string = '全部'; // '全部', '本月', '本周', '今日'
  @State rangeOptions: string[] = ['全部', '本月', '本周', '今日'];
  
  // 图表数据
  @State chartData: ChartItem[] = [];
  
  // 排行榜数据
  @State topExpenses: ExpenseItem[] = [];
  
  // 分享状态
  @State isSharing: boolean = false;
  
  // 数据库实例
  private prefs: dataPreferences.Preferences | null = null;
  
  // 统计页面生命周期
  private refreshInterval: number = 2000; // 刷新间隔（毫秒）
  
  aboutToAppear() {
    // 初始化数据库并加载记录
    this.initPreferences().then(() => {
      this.loadRecords();
      // 记录初始刷新时间
      AppStorage.Set('lastRefreshTimestamp', Date.now());
    });
    
    // 检查初始刷新标志
    if (this.refreshFlag) {
      console.info('统计页面初始化时检测到刷新标志');
      AppStorage.Set('refreshStatisticsFlag', false);
    }
  }
  
  // 页面显示时刷新数据
  onPageShow() {
    // 检查refreshFlag，如果为true则刷新数据
    if (this.refreshFlag) {
      console.info('统计页面检测到刷新标志为true，正在刷新数据');
      
      // 判断是否需要刷新（避免频繁刷新）
      const now = Date.now();
      if (now - this.lastRefreshTime > this.refreshInterval) {
        // 每次页面显示时重新加载数据，确保统计结果是最新的
        if (this.prefs) {
          this.loadRecords();
          console.info('统计页面显示，刷新数据');
        } else {
          // 如果prefs未初始化，重新初始化并加载
          this.initPreferences().then(() => {
            this.loadRecords();
          });
        }
        
        // 更新刷新时间并重置刷新标志
        AppStorage.Set('lastRefreshTimestamp', now);
        AppStorage.Set('refreshStatisticsFlag', false);
      } else {
        console.info('统计页面显示，跳过刷新（间隔太短）');
        // 仍然需要重置标志，避免下次不必要的刷新
        AppStorage.Set('refreshStatisticsFlag', false);
      }
    } else {
      // 如果没有特殊刷新标志，但页面长时间未刷新，也应该刷新
      const now = Date.now();
      if (now - this.lastRefreshTime > 10000) { // 10秒
        console.info('统计页面超过10秒未刷新，执行常规刷新');
        if (this.prefs) {
          this.loadRecords();
        }
        AppStorage.Set('lastRefreshTimestamp', now);
      }
    }
  }
  
  // 每次页面隐藏时执行
  onPageHide() {
    console.info('统计页面隐藏');
  }
  
  async initPreferences() {
    try {
      this.prefs = await dataPreferences.getPreferences(getContext(this), 'foodRecords');
    } catch (err) {
      console.error(`初始化记录存储失败: ${JSON.stringify(err)}`);
      promptAction.showToast({ message: '加载数据失败' });
    }
  }
  
  async loadRecords() {
    if (!this.prefs) {
      console.info('数据库实例未初始化，尝试重新初始化');
      try {
        await this.initPreferences();
        if (!this.prefs) {
          console.error('重新初始化数据库失败');
          return Promise.reject('数据库初始化失败');
        }
      } catch (err) {
        console.error(`重新初始化数据库失败: ${JSON.stringify(err)}`);
        return Promise.reject(err);
      }
    }
    
    try {
      // 获取所有记录键
      const keysObj = await this.prefs.getAll();
      const recordList: DetailFoodRecord[] = [];
      
      // 遍历所有记录 - 使用键值方式获取数据
      const allKeys = Object.keys(keysObj);
      console.info(`找到 ${allKeys.length} 个键，准备解析记录`);
      
      // 记录解析成功和失败的数量用于调试
      let successCount = 0;
      let failCount = 0;
      
      for (let i = 0; i < allKeys.length; i++) {
        const key = allKeys[i];
        if (key.startsWith('record_')) {
          try {
            // 直接从 prefs 获取值而不是使用索引访问
            const recordStr = await this.prefs.get(key, "") as string;
            if (recordStr && recordStr.length > 0) {
              try {
                const record = JSON.parse(recordStr) as DetailFoodRecord;
                recordList.push(record);
                successCount++;
              } catch (e) {
                console.error(`解析记录失败 [${key}]: ${JSON.stringify(e)}`);
                failCount++;
              }
            }
          } catch (err) {
            console.error(`获取记录 [${key}] 失败: ${JSON.stringify(err)}`);
            failCount++;
          }
        }
      }
      
      console.info(`记录解析完成: 成功=${successCount}, 失败=${failCount}`);
      
      if (recordList.length === 0) {
        console.info('未找到有效记录');
        return Promise.resolve(); // 即使没有记录也算成功
      }
      
      // 按时间戳降序排列
      this.records = recordList.sort((a, b) => {
        return parseInt(b.timestamp) - parseInt(a.timestamp);
      });
      
      console.info(`成功加载 ${this.records.length} 条记录，准备计算统计数据`);
      
      // 计算统计数据
      this.calculateStatistics();
      
      return Promise.resolve();
    } catch (err) {
      console.error(`加载记录失败: ${JSON.stringify(err)}`);
      promptAction.showToast({ 
        message: '加载数据失败，请重试',
        duration: 2000
      });
      return Promise.reject(err);
    }
  }
  
  // 计算统计数据
  calculateStatistics() {
    if (this.records.length === 0) return;
    
    // 过滤记录
    let filteredRecords = this.records;
    
    // 使用记录中的日期字段(record.date)而不是系统当前时间
    // 获取当前日期字符串
    const now = new Date();
    // 当前日期 格式：2025年05月13日
    const currentDateStr = `${now.getFullYear()}年${String(now.getMonth() + 1).padStart(2, '0')}月${String(now.getDate()).padStart(2, '0')}日`;
    // 当前月份 格式：2025年05月
    const currentMonthStr = `${now.getFullYear()}年${String(now.getMonth() + 1).padStart(2, '0')}月`;
    
    // 获取本周的日期范围（周一到周日）
    const weekDates: string[] = [];
    const weekStart = new Date(now);
    weekStart.setDate(now.getDate() - (now.getDay() || 7) + 1); // 设置为本周一
    for (let i = 0; i < 7; i++) {
      const day = new Date(weekStart);
      day.setDate(weekStart.getDate() + i);
      const dateStr = `${day.getFullYear()}年${String(day.getMonth() + 1).padStart(2, '0')}月${String(day.getDate()).padStart(2, '0')}日`;
      weekDates.push(dateStr);
    }
    
    if (this.selectedRange === '今日') {
      // 根据记录的日期字段(record.date)过滤，不使用系统时间
      filteredRecords = this.records.filter(r => {
        // 判断记录的日期字段是否与当前日期相同
        return r.date === currentDateStr;
      });
    } else if (this.selectedRange === '本周') {
      // 根据记录的日期字段判断是否在本周内
      filteredRecords = this.records.filter(r => {
        return weekDates.includes(r.date);
      });
    } else if (this.selectedRange === '本月') {
      // 根据记录的日期字段判断是否在本月内
      filteredRecords = this.records.filter(r => {
        // 判断记录日期是否以当前年月开头
        return r.date.startsWith(currentMonthStr);
      });
    }
    
    // 计算总支出
    this.totalExpense = filteredRecords.reduce((sum, record) => {
      return sum + (parseFloat(record.price) || 0);
    }, 0);
    
    // 记录数
    this.recordCount = filteredRecords.length;
    
    // 平均每次消费
    this.avgExpense = this.recordCount ? this.totalExpense / this.recordCount : 0;
    
    // 计算标签统计
    const tagMap = new Map<string, TagStatInfo>();
    
    filteredRecords.forEach(record => {
      const price = parseFloat(record.price) || 0;
      
      // 处理标签
      if (record.tags && record.tags.length > 0) {
        record.tags.forEach(tag => {
          if (!tagMap.has(tag)) {
            const newStat: TagStatInfo = { count: 0, amount: 0 };
            tagMap.set(tag, newStat);
          }
          const stat = tagMap.get(tag);
          if (stat) {
            stat.count += 1;
            stat.amount += price;
          }
        });
      } else {
        // 无标签的记录
        if (!tagMap.has('未分类')) {
          const newStat: TagStatInfo = { count: 0, amount: 0 };
          tagMap.set('未分类', newStat);
        }
        const stat = tagMap.get('未分类');
        if (stat) {
          stat.count += 1;
          stat.amount += price;
        }
      }
    });
    
    // 转换为数组并排序
    const tagStatsArray: TagStat[] = [];
    tagMap.forEach((value, key) => {
      const tagStat: TagStat = {
        tag: key,
        count: value.count,
        amount: value.amount
      };
      tagStatsArray.push(tagStat);
    });
    this.tagStats = tagStatsArray.sort((a, b) => b.amount - a.amount);
    
    // 计算图表数据
    const dateMap = new Map<string, number>();
    
    // 获取最近7天的日期作为初始日期
    const dates: string[] = [];
    for (let i = 6; i >= 0; i--) {
      const d = new Date();
      d.setDate(d.getDate() - i);
      const dateStr = `${d.getMonth() + 1}/${d.getDate()}`;
      dates.push(dateStr);
      dateMap.set(dateStr, 0);
    }
    
    // 计算每日消费
    filteredRecords.forEach(record => {
      // 从日期字符串中提取月和日，格式：5月13日
      const match = record.date.match(/(\d+)月(\d+)日/);
      if (match && match.length >= 3) {
        const month = parseInt(match[1]);
        const day = parseInt(match[2]);
        const dateStr = `${month}/${day}`;
        
        const price = parseFloat(record.price) || 0;
        
        if (dateMap.has(dateStr)) {
          const currentAmount = dateMap.get(dateStr);
          if (currentAmount !== undefined) {
            dateMap.set(dateStr, currentAmount + price);
          }
        }
      }
    });
    
    // 生成图表数据
    const chartDataArray: ChartItem[] = [];
    for (let i = 0; i < dates.length; i++) {
      const date = dates[i];
      const amount = dateMap.get(date) || 0;
      const chartItem: ChartItem = { date, amount };
      chartDataArray.push(chartItem);
    }
    this.chartData = chartDataArray;
    
    // 计算Top5消费
    const foodMap = new Map<string, number>();
    
    filteredRecords.forEach(record => {
      const price = parseFloat(record.price) || 0;
      const food = record.food;
      
      if (food) {
        if (!foodMap.has(food)) {
          foodMap.set(food, 0);
        }
        const currentAmount = foodMap.get(food);
        if (currentAmount !== undefined) {
          foodMap.set(food, currentAmount + price);
        }
      }
    });
    
    // 转换为数组并排序取前5
    const topExpensesArray: ExpenseItem[] = [];
    foodMap.forEach((value, key) => {
      const expenseItem: ExpenseItem = {
        food: key,
        amount: value
      };
      topExpensesArray.push(expenseItem);
    });
    this.topExpenses = topExpensesArray
      .sort((a, b) => b.amount - a.amount)
      .slice(0, 5);
    
    // 单独计算今日和本月支出
    // 今日支出：根据记录的日期字段过滤
    this.todayExpense = this.records
      .filter(r => r.date === currentDateStr)
      .reduce((sum, record) => sum + (parseFloat(record.price) || 0), 0);
      
    // 本月支出：根据记录的日期字段判断是否在本月内
    this.monthlyExpense = this.records
      .filter(r => r.date.startsWith(currentMonthStr))
      .reduce((sum, record) => sum + (parseFloat(record.price) || 0), 0);
  }
  
  // 计算柱状图高度的方法
  getColumnHeight(amount: number): number {
    // 获取最大值用于比例计算
    let maxValue = 1; // 默认最小值
    for(let i = 0; i < this.chartData.length; i++) {
      if(this.chartData[i].amount > maxValue) {
        maxValue = this.chartData[i].amount;
      }
    }
    
    // 计算高度
    if(amount > 0) {
      const calculatedHeight = 80 * (amount / maxValue);
      return calculatedHeight < 10 ? 10 : calculatedHeight;
    } else {
      return 2; // 最小高度
    }
  }
  
  // 分享统计数据
  async shareStatistics() {
    if (this.isSharing) {
      return; // 防止重复点击
    }
    
    this.isSharing = true;
    try {
      const context = getContext(this) as common.UIAbilityContext;
      
      // 构建分享文本，包含统计信息
      let shareText = `我的消费统计（${this.selectedRange}）\n\n`;
      
      // 添加总体统计
      shareText += `总消费: ¥${this.totalExpense.toFixed(2)}\n`;
      shareText += `记录数: ${this.recordCount}\n`;
      
      if (this.recordCount > 0) {
        shareText += `平均每次: ¥${this.avgExpense.toFixed(2)}\n`;
      }
      
      shareText += `今日消费: ¥${this.todayExpense.toFixed(2)}\n`;
      shareText += `本月消费: ¥${this.monthlyExpense.toFixed(2)}\n\n`;
      
      // 添加标签统计
      if (this.tagStats.length > 0) {
        shareText += `【标签统计】\n`;
        // 最多显示前5个标签
        for (let i = 0; i < Math.min(5, this.tagStats.length); i++) {
          const tag = this.tagStats[i];
          shareText += `${tag.tag}: ¥${tag.amount.toFixed(2)} (${tag.count}次)\n`;
        }
        shareText += '\n';
      }
      
      // 添加最近消费趋势
      if (this.chartData.length > 0) {
        shareText += `【最近消费趋势】\n`;
        for (let i = 0; i < this.chartData.length; i++) {
          const item = this.chartData[i];
          shareText += `${item.date}: ¥${item.amount.toFixed(2)}\n`;
        }
        shareText += '\n';
      }
      
      // 添加支出排行榜
      if (this.topExpenses.length > 0) {
        shareText += `【支出排行榜】\n`;
        for (let i = 0; i < this.topExpenses.length; i++) {
          const item = this.topExpenses[i];
          shareText += `${i + 1}. ${item.food}: ¥${item.amount.toFixed(2)}\n`;
        }
        shareText += '\n';
      }
      
      // 添加应用标识
      shareText += '\n——来自"吃了吗"应用';
      
      // 创建分享数据
      const shareData = new systemShare.SharedData({
        utd: utd.UniformDataType.TEXT,
        content: shareText,
        title: '我的消费统计',
        description: `${this.selectedRange}消费统计数据`
      });
      
      // 创建分享控制器
      const shareController = new systemShare.ShareController(shareData);
      
      // 显示系统分享面板
      await shareController.show(context, {
        selectionMode: systemShare.SelectionMode.SINGLE,
        previewMode: systemShare.SharePreviewMode.DETAIL
      });
      console.info('消费统计分享面板已打开');
      
    } catch (err) {
      console.error(`分享统计数据失败: ${JSON.stringify(err)}`);
      promptAction.showToast({
        message: '分享失败',
        duration: 2000
      });
    } finally {
      this.isSharing = false;
    }
  }

  build() {
    Column() {
      // 顶部导航栏
      Row() {
        Text('消费统计')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          //.margin({ left: 16 })
          
        Blank()
        
        // 添加分享按钮
        Image($r('app.media.ic_public_share_filled'))
          .width(28)
          .height(28)
          .margin({ right: 16 })
          .fillColor('#333333')
          .onClick(() => {
            this.shareStatistics();
          })
      }
      .width('100%')
      .height(56)
      //.backgroundColor('rgba(255,229,204,0.60)')
      .padding({ left: 8, right: 16 })
      .align(Alignment.Center)
      
      // 添加下拉刷新
      Refresh({ refreshing: this.isRefreshing }) {
        // 内容区域
        Scroll() {
          Column() {
            // 时间范围选择
            Row() {
              ForEach(this.rangeOptions, (option: string) => {
                Text(option)
                  .fontSize(14)
                  .fontColor(this.selectedRange === option ? '#f35626' : '#666')
                  .fontWeight(this.selectedRange === option ? FontWeight.Bold : FontWeight.Normal)
                  .padding(10)
                  .backgroundColor(this.selectedRange === option ? '#ffe5cc' : 'transparent')
                  .borderRadius(20)
                  .margin({ right: 8 })
                  .onClick(() => {
                    this.selectedRange = option;
                    this.calculateStatistics();
                  })
              })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 16, bottom: 8 })
            .justifyContent(FlexAlign.SpaceAround)
            
            // 总计统计卡片
            Column() {
              Text('总消费金额')
                .fontSize(14)
                .fontColor('#666')
                .margin({ bottom: 4 })
                
              Text(`¥${this.totalExpense.toFixed(2)}`)
                .fontSize(32)
                .fontWeight(FontWeight.Bold)
                .fontColor('#f35626')
                
              Divider()
                .width('100%')
                .height(1)
                .color('#f0f0f0')
                .margin({ top: 16, bottom: 16 })
                
              Row() {
                Column() {
                  Text('今日消费')
                    .fontSize(12)
                    .fontColor('#666')
                    .margin({ bottom: 4 })
                    
                  Text(`¥${this.todayExpense.toFixed(2)}`)
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#333')
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Center)
                
                Column() {
                  Text('本月消费')
                    .fontSize(12)
                    .fontColor('#666')
                    .margin({ bottom: 4 })
                    
                  Text(`¥${this.monthlyExpense.toFixed(2)}`)
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#333')
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Center)
                
                Column() {
                  Text('记录数')
                    .fontSize(12)
                    .fontColor('#666')
                    .margin({ bottom: 4 })
                    
                  Text(`${this.recordCount}`)
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#333')
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Center)
              }
              .width('100%')
            }
            .width('92%')
            .padding(16)
            .backgroundColor('#fff')
            .borderRadius(12)
            .margin({ top: 16 })
            
            // 消费趋势图
            Column() {
              Row() {
                Text('消费趋势')
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#333')
                  
                Blank()
                
                Text(`展示最近7天数据`)
                  .fontSize(12)
                  .fontColor('#999')
              }
              .width('100%')
              .margin({ bottom: 16 })
              
              // 简易图表
              Stack() {
                // Y轴网格线
                Column() {
                  Divider().color('#f0f0f0').width('100%').margin({ top: 0 })
                  Divider().color('#f0f0f0').width('100%').margin({ top: 40 })
                  Divider().color('#f0f0f0').width('100%').margin({ top: 40 })
                  Divider().color('#f0f0f0').width('100%').margin({ top: 40 })
                }
                .width('100%')
                .height(160)
                
                // 柱状图
                Row() {
                  ForEach(this.chartData, (item: ChartItem) => {
                    Column() {
                      // 使用计算高度的方法
                      Column() {}
                        .width(24)
                        .height(this.getColumnHeight(item.amount))
                        .backgroundColor('#f35626')
                        .borderRadius({ topLeft: 4, topRight: 4 })
                        
                      Text(item.date)
                        .fontSize(10)
                        .fontColor('#999')
                        .margin({ top: 4 })
                        
                      Text(`¥${item.amount.toFixed(0)}`)
                        .fontSize(10)
                        .fontColor('#666')
                        .margin({ top: 2 })
                    }
                    .height(160)
                    .alignItems(HorizontalAlign.Center)
                    .justifyContent(FlexAlign.End)
                    .layoutWeight(1)
                  })
                }
                .width('100%')
                .height(160)
                .padding({ left: 16, right: 16 })
              }
              .width('100%')
              .height(160)
            }
            .width('92%')
            .padding(16)
            .backgroundColor('#fff')
            .borderRadius(12)
            .margin({ top: 16 })
            
            // 标签统计
            Column() {
              Text('标签统计')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333')
                .margin({ bottom: 16 })
                
              List() {
                ForEach(this.tagStats.slice(0, 5), (item: TagStat) => {
                  ListItem() {
                    Row() {
                      Text(item.tag)
                        .fontSize(14)
                        .fontColor('#333')
                        .fontWeight(FontWeight.Medium)
                        
                      Blank()
                      
                      Text(`¥${item.amount.toFixed(2)}`)
                        .fontSize(14)
                        .fontColor('#f35626')
                        .fontWeight(FontWeight.Medium)
                        
                      Text(`(${item.count}次)`)
                        .fontSize(12)
                        .fontColor('#999')
                        .margin({ left: 8 })
                    }
                    .width('100%')
                    .padding({ top: 12, bottom: 12 })
                  }
                })
              }
              .divider({ strokeWidth: 1, color: '#f0f0f0' })
            }
            .width('92%')
            .padding(16)
            .backgroundColor('#fff')
            .borderRadius(12)
            .margin({ top: 16 })
            
            // 支出排行榜
            Column() {
              Text('支出排行榜')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333')
                .margin({ bottom: 16 })
                
              List() {
                ForEach(this.topExpenses, (item: ExpenseItem, index: number) => {
                  ListItem() {
                    Row() {
                      Text(`${index + 1}`)
                        .fontSize(16)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(index < 3 ? '#f35626' : '#999')
                        .width(24)
                        
                      Text(item.food)
                        .fontSize(14)
                        .fontColor('#333')
                        .margin({ left: 8 })
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        
                      Blank()
                      
                      Text(`¥${item.amount.toFixed(2)}`)
                        .fontSize(14)
                        .fontColor('#f35626')
                        .fontWeight(FontWeight.Medium)
                    }
                    .width('100%')
                    .padding({ top: 12, bottom: 12 })
                  }
                })
              }
              .divider({ strokeWidth: 1, color: '#f0f0f0' })
            }
            .width('92%')
            .padding(16)
            .backgroundColor('#fff')
            .borderRadius(12)
            .margin({ top: 16, bottom: 24 })
            
            if (this.records.length === 0) {
              Column() {
                Image($r('app.media.ic_gallery_discover'))
                  .width(120)
                  .height(120)
                  .opacity(0.6)
                  
                Text('暂无消费记录')
                  .fontSize(16)
                  .fontColor('#999')
                  .margin({ top: 16 })
              }
              .width('100%')
              .margin({ top: 50 })
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
        }
        .layoutWeight(1)
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring)
      }
      .width('100%')
      .layoutWeight(1)
      //.backgroundColor('rgba(253, 232, 213, 0.60)')
      //.edgeEffect(EdgeEffect.Spring)
      .onRefreshing(() => {
        this.isRefreshing = true;
        // 执行刷新操作
        this.loadRecords().then(() => {
          // 完成刷新
          setTimeout(() => {
            this.isRefreshing = false;
            promptAction.showToast({ message: '刷新成功', duration: 1500 });
          }, 1000); // 给一点加载时间的体验
        }).catch((err: Error) => {
          console.error(`刷新失败: ${JSON.stringify(err)}`);
          this.isRefreshing = false;
          promptAction.showToast({ message: '刷新失败', duration: 1500 });
        });
      })
    }
    .width('100%')
    .height('100%')
    //.backgroundColor('#f5f5f5')
  }
} 