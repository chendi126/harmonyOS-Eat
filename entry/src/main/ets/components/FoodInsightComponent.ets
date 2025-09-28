import dataPreferences from '@ohos.data.preferences';
import { DetailFoodRecord } from '../pages/record_food';
import { FoodRecord } from '../pages/Index';
import { ColorUtils } from '../utils/ColorUtils';

// 定义分类项接口
interface CategoryItem {
  name: string;
  count: number;
}

// 定义错误对象接口
interface ErrorInfo {
  toString(): string;
}

@Component
export struct FoodInsightComponent {
  @State foodCategories: Map<string, number> = new Map<string, number>();
  @State mostFrequentFood: string = '还没有足够的数据';
  @State healthScore: number = 0;
  @State healthMessage: string = '开始记录饮食，获取健康评分';
  @State spendingTrend: string = '记录更多数据，分析消费趋势';
  @State recommendations: string[] = ['多样化饮食有助健康', '适当控制每餐消费'];
  @State isAnalyzing: boolean = false;
  @State hasData: boolean = false;

  // 分析用户的记录数据
  async analyzeData() {
    this.isAnalyzing = true;
    
    try {
      const prefs = await dataPreferences.getPreferences(getContext(this), 'foodRecords');
      const allValues = await prefs.getAll() as Record<string, dataPreferences.ValueType>;
      
      // 记录食物分类
      const categories = new Map<string, number>();
      const foodCounts = new Map<string, number>();
      const prices: number[] = [];
      
      // 临时存储所有解析的记录
      const records: Array<DetailFoodRecord | FoodRecord> = [];
      
      Object.values(allValues).forEach((value) => {
        try {
          const recordStr = value as string;
          const record = JSON.parse(recordStr) as DetailFoodRecord | FoodRecord;
          records.push(record);
          
          // 统计食物出现频率
          if (record.food) {
            const existingCount = foodCounts.get(record.food) || 0;
            foodCounts.set(record.food, existingCount + 1);
          }
          
          // 收集价格数据
          if (record.price) {
            prices.push(Number(record.price));
          }
          
          // 统计标签数据（如果有）
          const detailRecord = record as DetailFoodRecord;
          if (detailRecord.tags && Array.isArray(detailRecord.tags)) {
            detailRecord.tags.forEach((tag: string) => {
              const existingCount = categories.get(tag) || 0;
              categories.set(tag, existingCount + 1);
            });
          }
        } catch (e) {
          const error = e as ErrorInfo;
          console.error('解析记录时出错:', error.toString());
        }
      });
      
      // 找出最常吃的食物
      let maxCount = 0;
      let mostFrequent = '';
      foodCounts.forEach((count, food) => {
        if (count > maxCount) {
          maxCount = count;
          mostFrequent = food;
        }
      });
      
      if (mostFrequent) {
        this.mostFrequentFood = `${mostFrequent} (${maxCount}次)`;
      }
      
      // 计算健康评分 (基于多样性)
      const uniqueFoods = foodCounts.size;
      const uniqueTags = categories.size;
      
      if (records.length > 0) {
        // 基于饮食多样性的简单评分算法
        this.healthScore = Math.min(Math.round((uniqueFoods + uniqueTags) / records.length * 50), 100);
        
        // 根据评分提供反馈
        if (this.healthScore < 30) {
          this.healthMessage = '建议增加饮食多样性';
        } else if (this.healthScore < 60) {
          this.healthMessage = '饮食多样性适中';
        } else if (this.healthScore < 80) {
          this.healthMessage = '不错的饮食多样性';
        } else {
          this.healthMessage = '出色的饮食多样性！';
        }
        
        // 分析消费趋势
        if (prices.length >= 5) {
          const recentPrices = prices.slice(-5);
          const avgRecent = recentPrices.reduce((a, b) => a + b, 0) / recentPrices.length;
          const avgOverall = prices.reduce((a, b) => a + b, 0) / prices.length;
          
          if (avgRecent > avgOverall * 1.2) {
            this.spendingTrend = '最近支出有所增加';
          } else if (avgRecent < avgOverall * 0.8) {
            this.spendingTrend = '最近支出有所减少';
          } else {
            this.spendingTrend = '支出保持稳定';
          }
        }
        
        // 生成个性化建议
        this.recommendations = [];
        
        if (uniqueFoods < 5 && records.length > 10) {
          this.recommendations.push('尝试更多种类的食物');
        }
        
        // 价格建议
        if (prices.length > 0) {
          const maxPrice = Math.max(...prices);
          const avgPrice = prices.reduce((a, b) => a + b, 0) / prices.length;
          if (maxPrice > avgPrice * 3) {
            this.recommendations.push('偶尔犒劳自己，但也要注意预算');
          }
        }
        
        // 默认建议
        if (this.recommendations.length === 0) {
          this.recommendations.push('继续保持良好的饮食习惯');
          this.recommendations.push('记录更多数据获取更精准的分析');
        }
        
        // 更新食物分类数据
        this.foodCategories = categories;
        this.hasData = true;
      }
    } catch (err) {
      const error = err as ErrorInfo;
      console.error('分析数据时出错:', error.toString());
    } finally {
      this.isAnalyzing = false;
    }
  }
  
  aboutToAppear() {
    this.analyzeData();
  }
  
  build() {
    Column() {
      // 标题部分
      Text('个人饮食洞察')
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .width('100%')
        .textAlign(TextAlign.Center)
        .margin({ top: 10, bottom: 15 })
      
      if (this.isAnalyzing) {
        // 加载状态
        LoadingProgress()
          .width(50)
          .height(50)
          .color(ColorUtils.ACCENT_COLOR)
        
        Text('正在分析您的饮食数据...')
          .fontSize(16)
          .margin({ top: 10 })
      } else if (!this.hasData) {
        // 无数据状态
        Column() {
          Image($r('app.media.canjv'))
            .width(120)
            .height(120)
            .opacity(0.6)
            .margin({ top: 20, bottom: 20 })
          
          Text('暂无足够的数据进行分析')
            .fontSize(16)
            .fontColor('#666')
          
          Text('记录更多美食体验，获取个性化饮食分析')
            .fontSize(14)
            .fontColor('#888')
            .margin({ top: 10 })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
      } else {
        // 有数据时的分析结果展示
        Scroll() {
          Column() {
            // 健康评分
            Row() {
              Column() {
                Text('饮食健康评分')
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .margin({ bottom: 8 })
                
                Row() {
                  Progress({ value: this.healthScore, total: 100 })
                    .color(this.getHealthScoreColor())
                    .width('80%')
                  
                  Text(`${this.healthScore}`)
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.getHealthScoreColor())
                    .margin({ left: 10 })
                }
                
                Text(this.healthMessage)
                  .fontSize(14)
                  .fontColor('#666')
                  .margin({ top: 5 })
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
            }
            .width('90%')
            .padding(15)
            .backgroundColor('rgba(255,255,255,0.8)')
            .borderRadius(15)
            .margin({ top: 10 })
            
            // 饮食习惯
            Row() {
              Column() {
                Text('饮食习惯分析')
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .margin({ bottom: 8 })
                
                Row() {
                  Text('最常吃的食物:')
                    .fontSize(14)
                    .fontColor('#666')
                  
                  Text(this.mostFrequentFood)
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(ColorUtils.ACCENT_COLOR)
                    .margin({ left: 5 })
                }
                .width('100%')
                .margin({ top: 5 })
                
                Row() {
                  Text('消费趋势:')
                    .fontSize(14)
                    .fontColor('#666')
                  
                  Text(this.spendingTrend)
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(ColorUtils.ACCENT_COLOR)
                    .margin({ left: 5 })
                }
                .width('100%')
                .margin({ top: 5 })
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
            }
            .width('90%')
            .padding(15)
            .backgroundColor('rgba(255,255,255,0.8)')
            .borderRadius(15)
            .margin({ top: 15 })
            
            // 食物分类分布
            if (this.foodCategories.size > 0) {
              Row() {
                Column() {
                  Text('食物标签分布')
                    .fontSize(16)
                    .fontWeight(FontWeight.Medium)
                    .margin({ bottom: 10 })
                  
                  // 显示前5个最常用的标签
                  ForEach(this.getTopCategories(5), (item: CategoryItem) => {
                    Row() {
                      Text(item.name)
                        .fontSize(14)
                        .fontColor('#333')
                        .width('40%')
                      
                      Progress({ value: item.count, total: this.getMaxCategoryCount() })
                        .color(ColorUtils.ACCENT_COLOR)
                        .width('45%')
                      
                      Text(`${item.count}`)
                        .fontSize(14)
                        .fontColor('#666')
                        .width('15%')
                        .textAlign(TextAlign.End)
                    }
                    .width('100%')
                    .margin({ top: 8 })
                  })
                }
                .alignItems(HorizontalAlign.Start)
                .width('100%')
              }
              .width('90%')
              .padding(15)
              .backgroundColor('rgba(255,255,255,0.8)')
              .borderRadius(15)
              .margin({ top: 15 })
            }
            
            // 个性化建议
            Row() {
              Column() {
                Text('个性化建议')
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .margin({ bottom: 10 })
                
                ForEach(this.recommendations, (recommendation: string) => {
                  Row() {
                    Image($r('app.media.ic_public_favorite'))
                      .width(16)
                      .height(16)
                      .fillColor(ColorUtils.ACCENT_COLOR)
                      .margin({ right: 8 })
                    
                    Text(recommendation)
                      .fontSize(14)
                      .fontColor('#333')
                  }
                  .alignItems(VerticalAlign.Center)
                  .width('100%')
                  .margin({ top: 5 })
                })
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
            }
            .width('90%')
            .padding(15)
            .backgroundColor('rgba(255,255,255,0.8)')
            .borderRadius(15)
            .margin({ top: 15, bottom: 20 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
        }
        .width('100%')
        .scrollBar(BarState.Off)
      }
      
      // 刷新按钮
      Button('刷新分析')
        .width('40%')
        .height(40)
        .fontSize(16)
        .fontColor(Color.White)
        .backgroundColor(ColorUtils.ACCENT_COLOR)
        .borderRadius(20)
        .margin({ top: 20, bottom: 20 })
        .onClick(() => {
          this.analyzeData();
        })
    }
    .width('100%')
    .height('100%')
    .padding(10)
    .backgroundColor('rgba(255,229,204,0.60)')
    .backdropBlur(10)
  }
  
  // 辅助方法，获取前N个最常用的标签
  private getTopCategories(n: number): CategoryItem[] {
    return Array.from(this.foodCategories.entries())
      .map((entry: [string, number]) => {
        const item: CategoryItem = {
          name: entry[0],
          count: entry[1]
        };
        return item;
      })
      .sort((a: CategoryItem, b: CategoryItem) => b.count - a.count)
      .slice(0, n);
  }
  
  // 获取最大标签计数
  private getMaxCategoryCount(): number {
    let max = 1; // 默认为1避免除以0
    this.foodCategories.forEach((count: number) => {
      if (count > max) max = count;
    });
    return max;
  }
  
  // 根据健康评分返回对应的颜色
  private getHealthScoreColor(): string {
    if (this.healthScore < 40) {
      return '#FF4D4F'; // 红色 - 健康评分低
    } else if (this.healthScore < 70) {
      return '#FAAD14'; // 黄色 - 健康评分中等
    } else {
      return '#52C41A'; // 绿色 - 健康评分高
    }
  }
} 