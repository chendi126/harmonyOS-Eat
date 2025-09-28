import router from '@ohos.router';
// 修改导入语句，明确导入FoodRecord
import { FoodRecord } from './Index'; // 保持不变，但确保Index.ets中已导出
import curve from '@ohos.curves';
import { DetailFoodRecord } from './record_food';
import { ColorUtils } from '../utils/ColorUtils';

@Entry
@Component
export struct CalendarPage {
  @State currentMonth: Date = new Date();
  @State selectedDate: string = '';
  @State dailyTotal: number = 0;
  @State records: Array<DetailFoodRecord | FoodRecord> = []; // 更新类型支持新旧两种格式
  @State offsetX: number = 0; // 添加这行
  @State dailyRecords: DetailFoodRecord[] = []; // 当日记录
  @State currentRecordView: boolean = false; // 控制是否显示每日记录详情
  @State animationState: number = 0; // 0: 无动画, 1: 进入动画, 2: 退出动画
  @State isShowingDetails: boolean = false; // 控制详情面板显示
  @State themeColor: string = '#F35626'; // 主题色
  @State gradientColors: string[] = ['#F35626', '#FF8C42']; // 渐变色
  @State headerHeight: number = 180; // 头部高度
  @State isMonthChanging: boolean = false; // 添加月份切换状态标志
  @State calendarScale: number = 1; // 添加用于日历缩放的状态
  @State calendarOpacity: number = 1; // 添加用于日历透明度的状态
  @State swipeDirection: number = 0; // -1: 向左, 0: 无, 1: 向右
  @State monthlyTotal: number = 0; // 月度总消费
  @State monthlyAverage: number = 0; // 月度日均消费
  @State monthlyHighest: number = 0; // 月度最高消费
  
  // 使用简单数组存储分类标签
  @State categoryNames: string[] = []; // 分类标签名称
  @State categoryAmounts: number[] = []; // 分类标签金额
  @State consumptionTips: string = ''; // 消费建议
  @State consumptionEmoji: string = '💡'; // 消费建议表情

  private isPageVisible: boolean = true; // 页面是否可见
  private weekDays: string[] = ['日', '一', '二', '三', '四', '五', '六'];
  private springCurve = curve.cubicBezierCurve(0.4, 0.0, 0.2, 1.0); // 弹性曲线
  private swipeCurve = curve.cubicBezierCurve(0.25, 0.1, 0.25, 1.0); // 更平滑的滑动曲线
  private tipsList: string[] = [
    '本月餐饮消费较上月减少，继续保持！',
    '本月有多天未记录消费，记得及时记录哦',
    '周末消费明显高于工作日，注意合理安排',
    '本月已超出预算，建议控制接下来的支出',
    '本月消费较为平稳，财务状况健康',
    '尝试减少外卖频次，可以省下不少开支',
    '记得多关注优惠活动，省钱小能手就是你',
    '本月伙食费占比较高，可以尝试自己下厨'
  ];
  private emojiList: string[] = ['💡', '💰', '📊', '🧾', '💸', '🍽️', '🛒', '💯'];
  
  // 页面显示时触发
  onPageShow() {
    this.isPageVisible = true;
    this.animationState = 1;
  }
  
  // 页面隐藏时触发
  onPageHide() {
    this.isPageVisible = false;
  }
  
  // 组件即将出现
  aboutToAppear() {
    this.isPageVisible = true;
    
    // 解析传入的记录
    try {
      const params = router.getParams();
      // 使用类型断言和属性访问方式替代索引访问
      const routerParams = params as Record<string, string>;
      if (params && routerParams.records) {
        this.records = JSON.parse(routerParams.records);
      }
    } catch (err) {
      console.error(`解析记录失败: ${JSON.stringify(err)}`);
    }
    
    // 初始化选中今天日期
    const today = new Date();
    this.selectedDate = `${today.getFullYear()}/${String(today.getMonth() + 1).padStart(2, '0')}/${String(today.getDate()).padStart(2, '0')}`;
    this.dailyTotal = this.getDailyTotal(today.getDate());
    this.updateDailyRecords(this.selectedDate);
    
    // 计算月度统计数据
    this.calculateMonthlyStatistics();
  }

  // 获取当月天数
  private getDaysInMonth(): number {
    return new Date(
      this.currentMonth.getFullYear(),
      this.currentMonth.getMonth() + 1,
      0
    ).getDate();
  }

  // 获取当月第一天是星期几
  private getFirstDayOfMonth(): number {
    return new Date(
      this.currentMonth.getFullYear(),
      this.currentMonth.getMonth(),
      1
    ).getDay();
  }

  // 规范化日期格式，用于比较
  private normalizeDate(dateStr: string): string {
    try {
      // 处理各种可能的日期格式
      if (dateStr.includes('年') && dateStr.includes('月') && dateStr.includes('日')) {
        // 处理 "YYYY年MM月DD日" 格式
        const parts = dateStr.match(/(\d{4})年(\d{1,2})月(\d{1,2})日/);
        if (parts && parts.length === 4) {
          const year = parts[1];
          const month = parts[2].padStart(2, '0');
          const day = parts[3].padStart(2, '0');
          return `${year}/${month}/${day}`;
        }
      } else if (dateStr.includes('/')) {
        // 已经是 "YYYY/MM/DD" 或类似格式
        const date = new Date(dateStr);
        if (!isNaN(date.getTime())) {
          const year = date.getFullYear();
          const month = String(date.getMonth() + 1).padStart(2, '0');
          const day = String(date.getDate()).padStart(2, '0');
          return `${year}/${month}/${day}`;
        }
      }
      
      // 最后尝试直接解析
      const date = new Date(dateStr);
      if (!isNaN(date.getTime())) {
        const year = date.getFullYear();
        const month = String(date.getMonth() + 1).padStart(2, '0');
        const day = String(date.getDate()).padStart(2, '0');
        return `${year}/${month}/${day}`;
      }
    } catch (e) {
      console.error(`日期格式化失败: ${dateStr}, 错误: ${JSON.stringify(e)}`);
    }
    
    // 无法解析时返回原始字符串
    return dateStr;
  }

  // 计算每日总消费
  private calculateDailyTotal(date: string): number {
    const normalizedTargetDate = this.normalizeDate(date);
    console.info(`计算日期 ${date} 的消费, 标准化后为 ${normalizedTargetDate}`);
    
    let total = 0;
    
    this.records.forEach(item => {
      const normalizedItemDate = this.normalizeDate(item.date);
      
      if (normalizedItemDate === normalizedTargetDate) {
        total += Number(item.price);
        console.info(`找到匹配记录: ${item.food}, 金额: ${item.price}`);
      }
    });
    
    console.info(`${normalizedTargetDate} 总消费: ${total}`);
    return total;
  }

  // 获取日期字符串
  private getDateStr(day: number): string {
    const year = this.currentMonth.getFullYear();
    const month = String(this.currentMonth.getMonth() + 1).padStart(2, '0');
    const dayStr = String(day).padStart(2, '0');
    return `${year}/${month}/${dayStr}`;
  }

  private getDailyTotal(day: number): number {
    const dateStr = this.getDateStr(day);
    return this.calculateDailyTotal(dateStr);
  }

  // 显示当天详细记录的方法
  private showDailyRecords(selectedDate: string): void {
    const normalizedTargetDate = this.normalizeDate(selectedDate);
    
    // 筛选出当天的记录
    const dailyRecords = this.records.filter(item => {
      const normalizedItemDate = this.normalizeDate(item.date);
      return normalizedItemDate === normalizedTargetDate;
    });
    
    console.info(`${normalizedTargetDate} 共有 ${dailyRecords.length} 条记录`);
    
    // 如果日后要显示详细记录，可以在这里返回或处理
    dailyRecords.forEach((record, index) => {
      const isNewFormat = (record as DetailFoodRecord).tags !== undefined;
      const recordType = isNewFormat ? "详细记录" : "简单记录";
      console.info(`记录${index+1} [${recordType}]: ${record.food}, ${record.price}元`);
    });
  }

  private updateDailyRecords(selectedDate: string): void {
    const normalizedTargetDate = this.normalizeDate(selectedDate);
    
    this.dailyRecords = this.records.filter(item => {
      const normalizedItemDate = this.normalizeDate(item.date);
      return normalizedItemDate === normalizedTargetDate;
    }) as DetailFoodRecord[];
  }

  // 获取消费等级 (0-5) 用于显示不同颜色深度
  private getExpenseLevel(amount: number): number {
    if (amount <= 0) return 0;
    if (amount < 20) return 1;
    if (amount < 50) return 2;
    if (amount < 100) return 3;
    if (amount < 200) return 4;
    return 5;
  }

  // 获取日期背景色
  private getDateBackgroundColor(amount: number): string {
    const level = this.getExpenseLevel(amount);
    const alpha = 0.1 + (level * 0.15); // 0.1, 0.25, 0.4, 0.55, 0.7, 0.85
    return `rgba(243, 86, 38, ${alpha})`;
  }

  // 判断是否是今天
  private isToday(day: number): boolean {
    const today = new Date();
    return (
      today.getFullYear() === this.currentMonth.getFullYear() &&
      today.getMonth() === this.currentMonth.getMonth() &&
      today.getDate() === day
    );
  }

  // 计算月度统计数据
  private calculateMonthlyStatistics() {
    // 获取当前月的年月
    const year = this.currentMonth.getFullYear();
    const month = this.currentMonth.getMonth() + 1;
    const daysInMonth = this.getDaysInMonth();
    
    // 重置数据
    this.monthlyTotal = 0;
    this.monthlyHighest = 0;
    let expenseDays = 0;
    
    // 使用简单数组收集标签
    let tagNames: string[] = [];
    let tagCounts: number[] = [];
    let tagAmounts: number[] = [];
    
    // 计算每一天的消费并汇总
    for (let day = 1; day <= daysInMonth; day++) {
      const dateStr = `${year}/${String(month).padStart(2, '0')}/${String(day).padStart(2, '0')}`;
      const dailyAmount = this.calculateDailyTotal(dateStr);
      
      // 累加总消费
      this.monthlyTotal += dailyAmount;
      
      // 更新最高消费
      if (dailyAmount > this.monthlyHighest) {
        this.monthlyHighest = dailyAmount;
      }
      
      // 计算有消费的天数
      if (dailyAmount > 0) {
        expenseDays++;
      }
      
      // 收集标签
      const normalizedTargetDate = this.normalizeDate(dateStr);
      for (let i = 0; i < this.records.length; i++) {
        const item = this.records[i];
        const normalizedItemDate = this.normalizeDate(item.date);
        
        if (normalizedItemDate === normalizedTargetDate) {
          // 提取标签或使用食物名称
          let foodTag = item.food;
          
          // 查找或添加标签
          let tagIndex = -1;
          for (let j = 0; j < tagNames.length; j++) {
            if (tagNames[j] === foodTag) {
              tagIndex = j;
              break;
            }
          }
          
          if (tagIndex >= 0) {
            // 更新现有标签
            tagCounts[tagIndex] += 1;
            tagAmounts[tagIndex] += Number(item.price);
          } else {
            // 添加新标签
            tagNames.push(foodTag);
            tagCounts.push(1);
            tagAmounts.push(Number(item.price));
          }
        }
      }
    }
    
    // 计算日均消费（只计算有消费的日子）
    this.monthlyAverage = expenseDays > 0 ? this.monthlyTotal / expenseDays : 0;
    
    // 对标签按金额排序
    this.sortTagsByAmount(tagNames, tagAmounts);
    
    // 只保留前10个标签
    const maxTags = Math.min(tagNames.length, 10);
    this.categoryNames = tagNames.slice(0, maxTags);
    this.categoryAmounts = tagAmounts.slice(0, maxTags);
    
    // 生成随机消费建议
    this.generateConsumptionTip();
  }

  // 按金额排序标签
  private sortTagsByAmount(names: string[], amounts: number[]): void {
    // 创建索引数组
    let indices: number[] = [];
    for (let i = 0; i < names.length; i++) {
      indices.push(i);
    }
    
    // 按金额排序索引
    for (let i = 0; i < indices.length; i++) {
      for (let j = i + 1; j < indices.length; j++) {
        if (amounts[indices[i]] < amounts[indices[j]]) {
          const temp = indices[i];
          indices[i] = indices[j];
          indices[j] = temp;
        }
      }
    }
    
    // 使用排序后的索引重新排列数组
    let sortedNames: string[] = [];
    let sortedAmounts: number[] = [];
    
    for (let i = 0; i < indices.length; i++) {
      sortedNames.push(names[indices[i]]);
      sortedAmounts.push(amounts[indices[i]]);
    }
    
    // 更新原数组
    for (let i = 0; i < names.length; i++) {
      names[i] = sortedNames[i];
      amounts[i] = sortedAmounts[i];
    }
  }

  // 生成消费建议
  private generateConsumptionTip() {
    const randomTipIndex = Math.floor(Math.random() * this.tipsList.length);
    const randomEmojiIndex = Math.floor(Math.random() * this.emojiList.length);
    this.consumptionTips = this.tipsList[randomTipIndex];
    this.consumptionEmoji = this.emojiList[randomEmojiIndex];
  }

  // 当月份变化时重新计算统计数据
  private changeMonth(offset: number) {
    if (this.isMonthChanging) return; // 如果正在切换月份，则忽略此次操作
    
    this.isMonthChanging = true; // 设置标志，表示正在切换月份
    this.swipeDirection = offset; // 设置滑动方向
    
    // 隐藏详情面板
    if (this.isShowingDetails) {
      animateTo({ duration: 200, curve: Curve.EaseOut }, () => {
        this.isShowingDetails = false;
      });
    }
    
    // 第一步：缩小并淡出当前日历
    animateTo({
      duration: 250,
      curve: this.swipeCurve,
      onFinish: () => {
        // 更新月份
        const newMonth = new Date(
          this.currentMonth.getFullYear(),
          this.currentMonth.getMonth() + offset,
          1
        );
        
        this.currentMonth = newMonth;
        
        // 重新计算月度统计数据
        this.calculateMonthlyStatistics();
        
        // 第二步：从另一侧淡入新日历
        animateTo({
          duration: 300,
          curve: this.springCurve,
          onFinish: () => {
            // 重置所有动画状态
            setTimeout(() => {
              this.swipeDirection = 0;
              this.offsetX = 0;
              this.calendarScale = 1;
              this.calendarOpacity = 1;
              
              // 延迟一下再允许下一次切换，防止快速点击
              setTimeout(() => {
                this.isMonthChanging = false;
              }, 100);
            }, 50);
          }
        }, () => {
          this.offsetX = 0;
          this.calendarScale = 1;
          this.calendarOpacity = 1;
        });
      }
    }, () => {
      // 设置动画效果 - 缩小并向一侧移动
      this.calendarScale = 0.9;
      this.calendarOpacity = 0.5;
      this.offsetX = offset * (offset > 0 ? -100 : 100);
    });
  }

  @Builder
  CalendarHeader() {
    Column() {
      // 顶部导航栏 - 使用渐变背景
      Stack() {
        // 渐变背景
        Column()
          .width('100%')
          .height(this.headerHeight)
          .backgroundColor(this.themeColor) // 使用单色背景代替渐变
          .borderRadius({ bottomLeft: 32, bottomRight: 32 })
        
        // 内容
        Column() {
          // 顶部导航
          Row() {
            Button({ type: ButtonType.Circle, stateEffect: true }) {
              Image($r('app.media.ic_public_back'))
                .width(24)
                .height(24)
                .fillColor(Color.White)
            }
            .width(40)
            .height(40)
            .backgroundColor('rgba(255, 255, 255, 0.2)')
            .onClick(() => {
              this.animationState = 2;
              setTimeout(() => {
                router.back();
              }, 300);
            })
            
            Text('消费日历')
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White)
              .margin({ left: 16 })
            
            Blank()
          }
          .width('100%')
          .height(56)
          .padding({ left: 16, right: 16 })
          // 设置顶部绘制延伸到状态栏
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
          
          // 月份导航 - 使用更现代的设计
          Row() {
            Button({ type: ButtonType.Circle, stateEffect: true }) {
              Image($r('app.media.ic_public_arrow_left_filled'))
                .width(24)
                .height(24)
                .fillColor(Color.White)
            }
            .width(44)
            .height(44)
            .backgroundColor('rgba(255, 255, 255, 0.2)')
            .onClick(() => {
              if (!this.isMonthChanging) {
                this.changeMonth(-1);
              }
            })

            Column() {
              Text(`${this.currentMonth.getFullYear()}`)
                .fontSize(16)
                .fontColor('rgba(255, 255, 255, 0.8)')
                .fontWeight(FontWeight.Medium)
              
              Text(`${this.currentMonth.getMonth() + 1}月`)
                .fontSize(28)
                .fontWeight(FontWeight.Bold)
                .fontColor(Color.White)
                .margin({ top: 4 })
            }
            .alignItems(HorizontalAlign.Center)
            .margin({ left: 20, right: 20 })

            Button({ type: ButtonType.Circle, stateEffect: true }) {
              Image($r('app.media.ic_public_arrow_right_filled'))
                .width(24)
                .height(24)
                .fillColor(Color.White)
            }
            .width(44)
            .height(44)
            .backgroundColor('rgba(255, 255, 255, 0.2)')
            .onClick(() => {
              if (!this.isMonthChanging) {
                this.changeMonth(1);
              }
            })
          }
          .width('100%')
          .margin({ top: 16, bottom: 20 })
          .justifyContent(FlexAlign.Center)
        }
        .width('100%')
        .height(this.headerHeight)
      }
    }
  }

  @Builder
  WeekdayHeader() {
    Row() {
      ForEach(this.weekDays, (day: string) => {
        Text(day)
          .width('14%')
          .textAlign(TextAlign.Center)
          .fontSize(16)
          .fontWeight(day === '日' || day === '六' ? FontWeight.Bold : FontWeight.Medium)
          .fontColor(day === '日' || day === '六' ? this.themeColor : ColorUtils.TEXT_PRIMARY)
      })
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .borderRadius(16)
    .backgroundColor(ColorUtils.BG_CARD)
  }

  @Builder
  CalendarGrid() {
    Grid() {
      // 空白填充
      ForEach(new Array(this.getFirstDayOfMonth()).fill(0), (_: number, index: number) => {
        GridItem() {
          Text('')
            .width('100%')
            .height('100%')
        }
      })

      // 日期格子
      ForEach(new Array(this.getDaysInMonth()).fill(0).map((_: number, i: number) => i + 1), (day: number) => {
        GridItem() {
          Column() {
            Stack() {
              // 背景圆圈 - 使用渐变效果
              if (this.getDailyTotal(day) > 0) {
                Circle()
                  .width(48)
                  .height(48)
                  .fill(this.getDateBackgroundColor(this.getDailyTotal(day)))
                  .visibility(this.selectedDate === this.getDateStr(day) ? Visibility.Hidden : Visibility.Visible)
              } else if (this.isToday(day)) {
                Circle()
                  .width(48)
                  .height(48)
                  .fill('rgba(0, 150, 255, 0.15)')
                  .visibility(this.selectedDate === this.getDateStr(day) ? Visibility.Hidden : Visibility.Visible)
              }
              
              // 选中状态圆圈
              if (this.selectedDate === this.getDateStr(day)) {
                Circle()
                  .width(48)
                  .height(48)
                  .fill('transparent')
                  .stroke(this.themeColor)
                  .strokeWidth(2)
              }
              
              // 日期数字
              Text(day.toString())
                .fontSize(this.selectedDate === this.getDateStr(day) || this.isToday(day) ? 18 : 16)
                .fontWeight(this.selectedDate === this.getDateStr(day) || this.isToday(day) ? 
                  FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.selectedDate === this.getDateStr(day) ? 
                  this.themeColor : 
                  (this.isToday(day) ? '#0096FF' : ColorUtils.TEXT_PRIMARY))
            }
            .width(48)
            .height(48)
            .margin({ bottom: 4 })
            
            // 金额显示 - 使用更美观的标签样式
            if (this.getDailyTotal(day) > 0) {
              Text(`¥${this.getDailyTotal(day)}`)
                .fontSize(12)
                .fontColor(this.themeColor)
                .fontWeight(FontWeight.Medium)
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .borderRadius(10)
                .backgroundColor('rgba(243, 86, 38, 0.1)')
            }
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .borderRadius(8)
          .onClick(() => {
            if (this.isMonthChanging) return; // 如果正在切换月份，忽略点击事件
            
            this.selectedDate = this.getDateStr(day);
            this.dailyTotal = this.getDailyTotal(day);
            this.updateDailyRecords(this.selectedDate);
            
            // 如果有消费记录，显示详情面板
            if (this.dailyTotal > 0) {
              animateTo({ duration: 300, curve: this.springCurve }, () => {
                this.isShowingDetails = true;
              })
            } else {
              animateTo({ duration: 300, curve: this.springCurve }, () => {
                this.isShowingDetails = false;
              })
            }
          })
        }
      })
    }
    .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr')
    .rowsTemplate('1fr 1fr 1fr 1fr 1fr 1fr')
    .width('100%')
    .aspectRatio(1)
    .backgroundColor(ColorUtils.BG_CARD)
    .borderRadius(16)
    .padding(10)
    .opacity(this.calendarOpacity)
    .scale({
      x: this.calendarScale,
      y: this.calendarScale,
      centerX: this.swipeDirection > 0 ? '0%' : '100%',  // 根据滑动方向设置缩放中心
      centerY: '50%'
    })
    .translate({
      x: this.offsetX
    })
    .animation({
      duration: 300,
      curve: this.swipeCurve
    })
  }

  @Builder
  MonthlyStatistics() {
    Column() {
      // 标题
      Row() {
        Text('月度统计')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(ColorUtils.TEXT_PRIMARY)
        
        Blank()
        
        Text(`${this.currentMonth.getFullYear()}年${this.currentMonth.getMonth() + 1}月`)
          .fontSize(14)
          .fontColor(ColorUtils.TEXT_SECONDARY)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 8 })
      
      // 统计卡片
      Row() {
        // 月度总消费
        Column() {
          Text('总消费')
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_SECONDARY)
          
          Text(`¥${this.monthlyTotal.toFixed(2)}`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.themeColor)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
        .padding({ top: 12, bottom: 12 })
        
        Divider()
          .vertical(true)
          .height(40)
          .color('rgba(0, 0, 0, 0.05)')
        
        // 日均消费
        Column() {
          Text('日均')
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_SECONDARY)
          
          Text(`¥${this.monthlyAverage.toFixed(2)}`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FF8C42')
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
        .padding({ top: 12, bottom: 12 })
        
        Divider()
          .vertical(true)
          .height(40)
          .color('rgba(0, 0, 0, 0.05)')
        
        // 最高消费
        Column() {
          Text('最高')
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_SECONDARY)
          
          Text(`¥${this.monthlyHighest.toFixed(2)}`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#4CAF50')
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
        .padding({ top: 12, bottom: 12 })
      }
      .width('100%')
      .backgroundColor(ColorUtils.BG_CARD)
      .borderRadius(16)
      .margin({ top: 8, bottom: 16 })
    }
    .width('100%')
  }

  @Builder
  CategoryTagsCloud() {
    Column() {
      // 标题
      Row() {
        Text('消费分类')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(ColorUtils.TEXT_PRIMARY)
        
        Blank()
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 8 })
      
      // 标签云
      Column() {
        if (this.categoryNames.length > 0) {
          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
            ForEach(this.categoryNames, (name: string, index: number) => {
              Text(name)
                .fontSize(14)
                .fontColor(this.themeColor)
                .backgroundColor('rgba(243, 86, 38, 0.1)')
                .borderRadius(16)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .margin({ right: 8, bottom: 8 })
            })
          }
          .padding({ left: 16, right: 16, top: 8, bottom: 16 })
        } else {
          Row() {
            Image($r('app.media.chopstick'))
              .width(32)
              .height(32)
              .objectFit(ImageFit.Contain)
              .opacity(0.5)
              .margin({ right: 8 })
            
            Text('本月暂无消费记录')
              .fontSize(16)
              .fontColor(ColorUtils.TEXT_HINT)
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .padding({ top: 24, bottom: 24 })
        }
      }
      .width('100%')
      .backgroundColor(ColorUtils.BG_CARD)
      .borderRadius(16)
    }
    .width('100%')
    .margin({ bottom: 16 })
  }

  @Builder
  SmartTipsCard() {
    Column() {
      // 标题
      Row() {
        Text('智能建议')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(ColorUtils.TEXT_PRIMARY)
        
        Blank()
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 8 })
      
      // 建议卡片
      Row() {
        Text(this.consumptionEmoji)
          .fontSize(36)
          .margin({ right: 16 })
        
        Text(this.consumptionTips)
          .fontSize(16)
          .fontColor(ColorUtils.TEXT_PRIMARY)
          .layoutWeight(1)
      }
      .width('100%')
      .backgroundColor(ColorUtils.BG_CARD)
      .borderRadius(16)
      .padding({ left: 16, right: 16, top: 16, bottom: 16 })
      .onClick(() => {
        // 点击更换建议
        this.generateConsumptionTip();
      })
    }
    .width('100%')
    .margin({ bottom: 16 })
  }

  @Builder
  DailyDetailPanel() {
    Column() {
      // 顶部拖动条
      Row()
        .width(36)
        .height(4)
        .borderRadius(2)
        .backgroundColor('rgba(0, 0, 0, 0.2)')
        .margin({ top: 12, bottom: 12 })
      
      // 日期和总额
      Row() {
        Column() {
          // 安全处理日期显示
          Text(this.getFormattedDatePart(1, 2))
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
          
          Text(this.getFormattedYear())
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_SECONDARY)
            .margin({ top: 4 })
        }
        
        Blank()
        
        Column() {
          Text('总消费')
            .fontSize(14)
            .fontColor(ColorUtils.TEXT_SECONDARY)
          
          Text(`¥${this.dailyTotal.toFixed(2)}`)
            .fontSize(28)
            .fontColor(this.themeColor)
            .fontWeight(FontWeight.Bold)
            .margin({ top: 4 })
        }
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 16, bottom: 16 })
      
      Divider()
        .width('90%')
        .color('rgba(0, 0, 0, 0.05)')
        .margin({ top: 8, bottom: 16 })
      
      // 详细记录列表
      List() {
        ForEach(this.dailyRecords, (record: DetailFoodRecord, index: number) => {
          ListItem() {
            Row() {
              // 左侧食物图标 - 使用渐变背景
              Stack() {
                Circle()
                  .width(48)
                  .height(48)
                  .fill('rgba(243, 86, 38, 0.1)')
                
                Image($r('app.media.chopstick'))
                  .width(28)
                  .height(28)
                  .objectFit(ImageFit.Contain)
              }
              .margin({ right: 16 })
              
              // 中间食物信息
              Column() {
                Text(record.food)
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .maxLines(1)
                
                if (record.tags) {
                  Row() {
                    ForEach(this.getTagsArray(record.tags), (tag: string) => {
                      Text(tag.trim())
                        .fontSize(12)
                        .backgroundColor('rgba(243, 86, 38, 0.1)')
                        .fontColor(this.themeColor)
                        .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                        .borderRadius(10)
                        .margin({ right: 6, top: 4 })
                    })
                  }
                }
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              
              // 右侧价格
              Text(`¥${Number(record.price).toFixed(2)}`)
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.themeColor)
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 16, bottom: 16 })
            .borderRadius(16)
            .backgroundColor(index % 2 === 0 ? 'rgba(0, 0, 0, 0.02)' : 'transparent')
          }
          .margin({ bottom: 8 })
        })
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ bottom: 16 })
      .edgeEffect(EdgeEffect.Spring)
      
      if (this.dailyRecords.length === 0) {
        Column() {
          Image($r('app.media.money'))
            .width(100)
            .height(100)
            .objectFit(ImageFit.Contain)
            .opacity(0.5)
            .margin({ bottom: 16 })
          
          Text('当日无消费记录')
            .fontSize(18)
            .fontColor(ColorUtils.TEXT_HINT)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('55%')
    .backgroundColor(ColorUtils.BG_CARD)
    .borderRadius({ topLeft: 24, topRight: 24 })
    .position({ y: this.isShowingDetails ? '45%' : '100%' })
    .animation({
      duration: 300,
      curve: this.springCurve
    })
  }

  private getFormattedDatePart(monthIndex: number, dayIndex: number): string {
    try {
      // 避免使用split方法，改用正则表达式提取日期部分
      if (typeof this.selectedDate === 'string') {
        const datePattern = /(\d{4})\/(\d{2})\/(\d{2})/;
        const matches = this.selectedDate.match(datePattern);
        
        if (matches && matches.length >= 4) {
          // matches[0]是完整匹配，matches[1]是年，matches[2]是月，matches[3]是日
          return `${matches[2]}月${matches[3]}日`;
        }
      }
    } catch (e) {
      console.error(`日期格式化失败: ${JSON.stringify(e)}`);
    }
    return "日期";
  }

  private getFormattedYear(): string {
    try {
      // 避免使用split方法，改用正则表达式提取年份
      if (typeof this.selectedDate === 'string') {
        const yearPattern = /^(\d{4})/;
        const matches = this.selectedDate.match(yearPattern);
        
        if (matches && matches.length >= 2) {
          return `${matches[1]}年`;
        }
      }
    } catch (e) {
      console.error(`年份格式化失败: ${JSON.stringify(e)}`);
    }
    return "";
  }

  // 添加一个安全处理标签的方法
  private getTagsArray(tags: string | string[]): string[] {
    try {
      if (typeof tags === 'string') {
        // 如果是字符串，使用正则表达式分割
        return tags.split(',').slice(0, 2);
      } else if (Array.isArray(tags)) {
        // 如果已经是数组，直接返回前两个元素
        return tags.slice(0, 2);
      }
    } catch (e) {
      console.error(`标签处理失败: ${JSON.stringify(e)}`);
    }
    return []; // 返回空数组作为默认值
  }

  build() {
    Stack() {
      // 背景图层
      Image($r('app.media.eat_background'))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
        .opacity(0.05)
      
      // 主内容层
      Column() {
        this.CalendarHeader()
        
        // 日历内容 - 使用Scroll包装内容区域
        Scroll() {
          Column() {
            this.WeekdayHeader()
            
            this.CalendarGrid()
            
            // 添加月度统计和新的组件
            this.MonthlyStatistics()
            
            this.CategoryTagsCloud()
            
            this.SmartTipsCard()
            
            // 添加底部间距，确保滚动时内容不会被遮挡
            Column()
              .width('100%')
              .height(20)
          }
          .width('100%')
          .padding(16)
        }
        .width('100%')
        .layoutWeight(1)
        .edgeEffect(EdgeEffect.Spring) // 添加边缘效果
        .scrollBar(BarState.Auto) // 自动显示滚动条
        .backgroundColor(ColorUtils.BG_PAGE)
        .borderRadius({ topLeft: 32, topRight: 32 })
        .margin({ top: -32 })
        .scale({
          x: this.animationState === 0 ? 1 : (this.animationState === 1 ? 1 : 0.9),
          y: this.animationState === 0 ? 1 : (this.animationState === 1 ? 1 : 0.9),
          centerX: '50%',
          centerY: '50%'
        })
        .opacity(this.animationState === 0 ? 1 : (this.animationState === 1 ? 1 : 0))
        .animation({
          duration: 300,
          curve: this.springCurve
        })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(ColorUtils.BG_PAGE)
      .backdropBlur(20)
      .gesture(
        PanGesture({ direction: PanDirection.Horizontal, distance: 5 }) // 降低触发阈值，提高灵敏度
          .onActionStart(() => {
            if (this.isMonthChanging) return; // 如果正在切换月份，忽略手势
            console.info('日历滑动开始');
          })
          .onActionUpdate((event?: GestureEvent) => {
            if (event && this.isPageVisible && !this.isMonthChanging) {
              // 让移动更加流畅，增加移动系数
              this.offsetX = event.offsetX * 0.8;
              
              // 随着滑动添加缩放和透明度效果
              const progress = Math.min(Math.abs(event.offsetX) / 300, 1);
              this.calendarScale = 1 - (progress * 0.1);
              this.calendarOpacity = 1 - (progress * 0.3);
              
              // 设置滑动方向
              this.swipeDirection = event.offsetX > 0 ? 1 : -1;
            }
          })
          .onActionEnd((event?: GestureEvent) => {
            if (!this.isPageVisible || this.isMonthChanging) return;
            
            if (event) {
              // 降低翻页阈值，提高灵敏度
              if (Math.abs(event.offsetX) > 80 || Math.abs(event.velocity) > 1000) {
                this.changeMonth(event.offsetX > 0 ? -1 : 1);
              } else {
                // 恢复原状的动画
                animateTo({
                  duration: 300,
                  curve: this.springCurve
                }, () => {
                  this.offsetX = 0;
                  this.calendarScale = 1;
                  this.calendarOpacity = 1;
                  this.swipeDirection = 0;
                });
              }
            }
          })
      )
      
      // 详情面板
      this.DailyDetailPanel()
    }
    .width('100%')
    .height('100%')
    .onAppear(() => {
      animateTo({ duration: 500, curve: this.springCurve }, () => {
        this.animationState = 0;
      })
    })
  }
}