import promptAction from '@ohos.promptAction';
import { DetailFoodRecord } from '../pages/record_food';
import { FoodRecord } from '../pages/Index';
import dataPreferences from '@ohos.data.preferences';
import { ColorUtils } from '../utils/ColorUtils';

interface NutrientData {
  name: string;
  value: number;
  unit: string;
  percent: number;
  color: string;
}

interface FoodNutrition {
  name: string;
  calories: number;
  nutrients: NutrientData[];
}

// 定义错误对象接口
interface ErrorInfo {
  toString(): string;
}

@Component
export struct NutritionComponent {
  @State isLoading: boolean = true;
  @State searchText: string = '';
  @State foodDatabase: FoodNutrition[] = [];
  @State selectedFood: FoodNutrition | null = null;
  @State recentFoods: string[] = [];
  @State dailyCalories: number = 0;
  @State weeklyCalories: number = 0;
  @State calorieGoal: number = 2000; // 默认每日卡路里目标
  @State dailyProgress: number = 0;
  @State foodHistory: DetailFoodRecord[] = [];
  @State nutritionBalance: Map<string, number> = new Map();
  @State showSetGoal: boolean = false;
  @State tempCalorieGoal: string = '2000';
  
  aboutToAppear() {
    // 初始化食物数据库
    this.initFoodDatabase();
    
    // 加载用户历史记录
    this.loadFoodHistory();
  }
  
  async loadFoodHistory() {
    try {
      const prefs = await dataPreferences.getPreferences(getContext(this), 'foodRecords');
      const allValues = await prefs.getAll() as Record<string, dataPreferences.ValueType>;
      
      // 临时存储所有解析的记录
      const records: DetailFoodRecord[] = [];
      const today = new Date();
      today.setHours(0, 0, 0, 0);
      const todayTimestamp = today.getTime();
      
      const oneWeekAgo = new Date();
      oneWeekAgo.setDate(oneWeekAgo.getDate() - 7);
      oneWeekAgo.setHours(0, 0, 0, 0);
      const weekAgoTimestamp = oneWeekAgo.getTime();
      
      // 卡路里计数器
      let todayCalories = 0;
      let weekCalories = 0;
      
      // 营养平衡累计
      const nutrients = new Map<string, number>();
      
      Object.values(allValues).forEach((value) => {
        try {
          const record = JSON.parse(value as string) as DetailFoodRecord;
          
          // 只处理有完整信息的详细记录
          if (record.food && record.timestamp) {
            const timestamp = parseInt(record.timestamp);
            const recordDate = new Date(timestamp);
            
            // 添加到历史记录
            records.push(record);
            
            // 收集最近的食物名称
            if (!this.recentFoods.includes(record.food) && this.recentFoods.length < 10) {
              this.recentFoods.push(record.food);
            }
            
            // 计算今日卡路里
            if (timestamp >= todayTimestamp) {
              const foodNutrition = this.getFoodNutrition(record.food);
              if (foodNutrition) {
                todayCalories += foodNutrition.calories;
                
                // 累计各营养素
                foodNutrition.nutrients.forEach((nutrient: NutrientData) => {
                  nutrients.set(
                    nutrient.name, 
                    (nutrients.get(nutrient.name) || 0) + nutrient.value
                  );
                });
              }
            }
            
            // 计算本周卡路里
            if (timestamp >= weekAgoTimestamp) {
              const foodNutrition = this.getFoodNutrition(record.food);
              if (foodNutrition) {
                weekCalories += foodNutrition.calories;
              }
            }
          }
        } catch (e) {
          const error = e as ErrorInfo;
          console.error('解析记录时出错:', error.toString());
        }
      });
      
      // 更新状态
      this.dailyCalories = todayCalories;
      this.weeklyCalories = weekCalories;
      this.dailyProgress = Math.min(Math.round((todayCalories / this.calorieGoal) * 100), 100);
      this.foodHistory = records;
      this.nutritionBalance = nutrients;
      this.isLoading = false;
    } catch (error) {
      const err = error as ErrorInfo;
      console.error('加载食物历史记录失败:', err.toString());
      this.isLoading = false;
    }
  }
  
  // 初始化食物数据库（简化版本）
  initFoodDatabase() {
    // 这里使用一个简化的食物数据库，实际应用中可能需要更复杂的数据结构和更真实的数据
    this.foodDatabase = [
      {
        name: '米饭',
        calories: 130,
        nutrients: [
          { name: '碳水化合物', value: 28, unit: 'g', percent: 9, color: '#4CAF50' },
          { name: '蛋白质', value: 2.7, unit: 'g', percent: 5, color: '#2196F3' },
          { name: '脂肪', value: 0.3, unit: 'g', percent: 1, color: '#FF9800' },
          { name: '纤维', value: 0.4, unit: 'g', percent: 2, color: '#9C27B0' }
        ]
      },
      {
        name: '面条',
        calories: 200,
        nutrients: [
          { name: '碳水化合物', value: 40, unit: 'g', percent: 13, color: '#4CAF50' },
          { name: '蛋白质', value: 7, unit: 'g', percent: 14, color: '#2196F3' },
          { name: '脂肪', value: 2, unit: 'g', percent: 3, color: '#FF9800' },
          { name: '纤维', value: 2, unit: 'g', percent: 8, color: '#9C27B0' }
        ]
      },
      {
        name: '牛肉',
        calories: 250,
        nutrients: [
          { name: '碳水化合物', value: 0, unit: 'g', percent: 0, color: '#4CAF50' },
          { name: '蛋白质', value: 26, unit: 'g', percent: 52, color: '#2196F3' },
          { name: '脂肪', value: 15, unit: 'g', percent: 23, color: '#FF9800' },
          { name: '铁', value: 3.5, unit: 'mg', percent: 18, color: '#795548' }
        ]
      },
      {
        name: '鸡胸肉',
        calories: 165,
        nutrients: [
          { name: '碳水化合物', value: 0, unit: 'g', percent: 0, color: '#4CAF50' },
          { name: '蛋白质', value: 31, unit: 'g', percent: 62, color: '#2196F3' },
          { name: '脂肪', value: 3.6, unit: 'g', percent: 5, color: '#FF9800' },
          { name: '钠', value: 74, unit: 'mg', percent: 3, color: '#E91E63' }
        ]
      },
      {
        name: '三明治',
        calories: 350,
        nutrients: [
          { name: '碳水化合物', value: 40, unit: 'g', percent: 13, color: '#4CAF50' },
          { name: '蛋白质', value: 15, unit: 'g', percent: 30, color: '#2196F3' },
          { name: '脂肪', value: 15, unit: 'g', percent: 23, color: '#FF9800' },
          { name: '钠', value: 600, unit: 'mg', percent: 26, color: '#E91E63' }
        ]
      },
      {
        name: '沙拉',
        calories: 120,
        nutrients: [
          { name: '碳水化合物', value: 10, unit: 'g', percent: 3, color: '#4CAF50' },
          { name: '蛋白质', value: 3, unit: 'g', percent: 6, color: '#2196F3' },
          { name: '脂肪', value: 8, unit: 'g', percent: 12, color: '#FF9800' },
          { name: '纤维', value: 5, unit: 'g', percent: 20, color: '#9C27B0' },
          { name: '维生素A', value: 300, unit: 'µg', percent: 33, color: '#8BC34A' }
        ]
      },
      {
        name: '披萨',
        calories: 285,
        nutrients: [
          { name: '碳水化合物', value: 35, unit: 'g', percent: 12, color: '#4CAF50' },
          { name: '蛋白质', value: 12, unit: 'g', percent: 24, color: '#2196F3' },
          { name: '脂肪', value: 10, unit: 'g', percent: 15, color: '#FF9800' },
          { name: '钠', value: 650, unit: 'mg', percent: 28, color: '#E91E63' },
          { name: '钙', value: 200, unit: 'mg', percent: 20, color: '#673AB7' }
        ]
      },
      {
        name: '汉堡',
        calories: 400,
        nutrients: [
          { name: '碳水化合物', value: 30, unit: 'g', percent: 10, color: '#4CAF50' },
          { name: '蛋白质', value: 20, unit: 'g', percent: 40, color: '#2196F3' },
          { name: '脂肪', value: 20, unit: 'g', percent: 31, color: '#FF9800' },
          { name: '钠', value: 800, unit: 'mg', percent: 35, color: '#E91E63' }
        ]
      },
      {
        name: '火锅',
        calories: 500,
        nutrients: [
          { name: '碳水化合物', value: 20, unit: 'g', percent: 7, color: '#4CAF50' },
          { name: '蛋白质', value: 30, unit: 'g', percent: 60, color: '#2196F3' },
          { name: '脂肪', value: 35, unit: 'g', percent: 54, color: '#FF9800' },
          { name: '钠', value: 1200, unit: 'mg', percent: 52, color: '#E91E63' }
        ]
      },
      {
        name: '麻辣烫',
        calories: 450,
        nutrients: [
          { name: '碳水化合物', value: 30, unit: 'g', percent: 10, color: '#4CAF50' },
          { name: '蛋白质', value: 25, unit: 'g', percent: 50, color: '#2196F3' },
          { name: '脂肪', value: 25, unit: 'g', percent: 38, color: '#FF9800' },
          { name: '钠', value: 1400, unit: 'mg', percent: 61, color: '#E91E63' }
        ]
      },
      {
        name: '小龙虾',
        calories: 300,
        nutrients: [
          { name: '碳水化合物', value: 5, unit: 'g', percent: 2, color: '#4CAF50' },
          { name: '蛋白质', value: 20, unit: 'g', percent: 40, color: '#2196F3' },
          { name: '脂肪', value: 15, unit: 'g', percent: 23, color: '#FF9800' },
          { name: '钠', value: 900, unit: 'mg', percent: 39, color: '#E91E63' }
        ]
      },
      {
        name: '煎饼果子',
        calories: 350,
        nutrients: [
          { name: '碳水化合物', value: 50, unit: 'g', percent: 17, color: '#4CAF50' },
          { name: '蛋白质', value: 10, unit: 'g', percent: 20, color: '#2196F3' },
          { name: '脂肪', value: 12, unit: 'g', percent: 18, color: '#FF9800' },
          { name: '钠', value: 500, unit: 'mg', percent: 22, color: '#E91E63' }
        ]
      },
      {
        name: '手抓饼',
        calories: 320,
        nutrients: [
          { name: '碳水化合物', value: 45, unit: 'g', percent: 15, color: '#4CAF50' },
          { name: '蛋白质', value: 8, unit: 'g', percent: 16, color: '#2196F3' },
          { name: '脂肪', value: 12, unit: 'g', percent: 18, color: '#FF9800' },
          { name: '钠', value: 450, unit: 'mg', percent: 20, color: '#E91E63' }
        ]
      },
      {
        name: '西红柿炒鸡蛋',
        calories: 180,
        nutrients: [
          { name: '碳水化合物', value: 5, unit: 'g', percent: 2, color: '#4CAF50' },
          { name: '蛋白质', value: 12, unit: 'g', percent: 24, color: '#2196F3' },
          { name: '脂肪', value: 13, unit: 'g', percent: 20, color: '#FF9800' },
          { name: '维生素C', value: 18, unit: 'mg', percent: 20, color: '#CDDC39' }
        ]
      },
      {
        name: '牛奶',
        calories: 120,
        nutrients: [
          { name: '碳水化合物', value: 12, unit: 'g', percent: 4, color: '#4CAF50' },
          { name: '蛋白质', value: 8, unit: 'g', percent: 16, color: '#2196F3' },
          { name: '脂肪', value: 4.5, unit: 'g', percent: 7, color: '#FF9800' },
          { name: '钙', value: 300, unit: 'mg', percent: 30, color: '#673AB7' }
        ]
      }
    ];
  }
  
  // 根据食物名称获取营养数据
  getFoodNutrition(foodName: string): FoodNutrition | null {
    const found = this.foodDatabase.find((item: FoodNutrition) => item.name === foodName);
    return found || null;
  }
  
  // 搜索食物
  searchFood() {
    if (this.searchText.trim()) {
      const found = this.foodDatabase.find((item: FoodNutrition) => 
        item.name.toLowerCase().includes(this.searchText.toLowerCase())
      );
      if (found) {
        this.selectedFood = found;
      } else {
        this.selectedFood = null;
        promptAction.showToast({ message: '未找到相关食物' });
      }
    }
  }
  
  // 更新每日卡路里目标
  updateCalorieGoal() {
    if (this.tempCalorieGoal) {
      const goal = parseInt(this.tempCalorieGoal);
      if (!isNaN(goal) && goal > 0) {
        this.calorieGoal = goal;
        this.dailyProgress = Math.min(Math.round((this.dailyCalories / this.calorieGoal) * 100), 100);
        this.showSetGoal = false;
      } else {
        promptAction.showToast({ message: '请输入有效的数值' });
      }
    }
  }
  
  // 获取营养素摄入百分比
  getNutrientPercent(nutrient: string): number {
    const value = this.nutritionBalance.get(nutrient) || 0;
    // 简化的每日推荐摄入量，实际应用中可能需要根据年龄、性别等因素调整
    const recommendations: Record<string, number> = {
      '碳水化合物': 300, // g
      '蛋白质': 50, // g
      '脂肪': 70, // g
      '纤维': 25, // g
      '钠': 2000, // mg
      '钙': 1000, // mg
      '铁': 15, // mg
      '维生素A': 900, // µg
    };
    
    const recommendedValue = recommendations[nutrient] || 100;
    return Math.min(Math.round((value / recommendedValue) * 100), 100);
  }
  
  // 获取营养素颜色
  getNutrientColor(nutrient: string): string {
    const colors: Record<string, string> = {
      '碳水化合物': ColorUtils.CARBS_COLOR,
      '蛋白质': ColorUtils.PROTEIN_COLOR,
      '脂肪': ColorUtils.FAT_COLOR,
      '纤维': ColorUtils.FIBER_COLOR,
      '钠': '#E91E63',
      '钙': '#673AB7',
      '铁': '#795548',
      '维生素A': '#8BC34A',
    };
    
    return colors[nutrient] || ColorUtils.ACCENT_COLOR;
  }
  
  // 获取营养素建议
  getNutritionSuggestions(): string[] {
    const suggestions: string[] = [];
    
    // 分析卡路里摄入
    if (this.dailyCalories > this.calorieGoal * 1.2) {
      suggestions.push('今日卡路里摄入过高，建议控制晚餐的量');
    } else if (this.dailyCalories < this.calorieGoal * 0.5 && this.dailyCalories > 0) {
      suggestions.push('今日卡路里摄入偏低，确保摄入足够的能量');
    }
    
    // 分析营养素平衡
    if (this.nutritionBalance.size > 0) {
      const protein = this.nutritionBalance.get('蛋白质') || 0;
      const carbs = this.nutritionBalance.get('碳水化合物') || 0;
      const fat = this.nutritionBalance.get('脂肪') || 0;
      
      // 蛋白质建议
      if (protein < 50 && this.dailyCalories > 1000) {
        suggestions.push('建议增加蛋白质摄入，如瘦肉、鸡蛋、豆类');
      }
      
      // 脂肪建议
      if (fat > 65) {
        suggestions.push('脂肪摄入偏高，建议减少油炸食品和高脂肪食物');
      }
      
      // 碳水化合物建议
      if (carbs > 300) {
        suggestions.push('碳水化合物摄入较多，注意控制精制碳水的摄入');
      }
      
      // 纤维素建议
      const fiber = this.nutritionBalance.get('纤维') || 0;
      if (fiber < 15 && this.dailyCalories > 1000) {
        suggestions.push('膳食纤维摄入不足，建议多吃蔬菜水果和全谷物');
      }
    }
    
    // 如果没有特定建议，给出一般性建议
    if (suggestions.length === 0) {
      suggestions.push('保持均衡饮食，多样化食物摄入');
      suggestions.push('建议每天摄入足够的蔬菜水果');
    }
    
    return suggestions;
  }
  
  build() {
    Column() {
      // 标题部分
      Text('营养成分分析')
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .width('100%')
        .textAlign(TextAlign.Center)
        .margin({ top: 10, bottom: 15 })
      
      // 使用Scroll组件包装内容，启用上下滑动
      Scroll() {
        Column() {
          if (this.isLoading) {
            // 加载状态
            LoadingProgress()
              .width(50)
              .height(50)
              .color(ColorUtils.ACCENT_COLOR)
            
            Text('正在加载营养数据...')
              .fontSize(16)
              .margin({ top: 10 })
          } else {
            // 卡路里目标和进度
            Row() {
              Column() {
                Row() {
                  Text('今日卡路里')
                    .fontSize(16)
                    .fontWeight(FontWeight.Medium)
                  
                  Blank()
                  
                  Text(`${this.dailyCalories} / ${this.calorieGoal} 卡路里`)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(ColorUtils.ACCENT_COLOR)
                }
                .width('100%')
                
                Progress({ value: this.dailyProgress, total: 100 })
                  .color(this.getCalorieProgressColor())
                  .width('100%')
                  .height(10)
                  .margin({ top: 5, bottom: 5 })
                
                Row() {
                  Text(`本周累计: ${this.weeklyCalories} 卡路里`)
                    .fontSize(14)
                    .fontColor('#666')
                  
                  Blank()
                  
                  Button('设置目标')
                    .fontSize(14)
                    .fontColor(Color.White)
                    .backgroundColor(ColorUtils.ACCENT_COLOR)
                    .width(80)
                    .height(30)
                    .onClick(() => {
                      this.showSetGoal = true;
                      this.tempCalorieGoal = this.calorieGoal.toString();
                    })
                }
                .width('100%')
              }
              .width('100%')
            }
            .width('90%')
            .padding(15)
            .backgroundColor('rgba(255,255,255,0.8)')
            .borderRadius(15)
            .margin({ top: 10, bottom: 15 })
            
            // 目标设置弹出层
            if (this.showSetGoal) {
              Column() {
                Text('设置每日卡路里目标')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .margin({ bottom: 15 })
                
                TextInput({ placeholder: '每日卡路里目标', text: this.tempCalorieGoal })
                  .width('80%')
                  .height(50)
                  .type(InputType.Number)
                  .backgroundColor('rgba(240,240,240,0.8)')
                  .onChange((value: string) => {
                    this.tempCalorieGoal = value;
                  })
                
                Row() {
                  Button('取消')
                    .width(100)
                    .height(40)
                    .backgroundColor('#ccc')
                    .margin({ top: 15, right: 15 })
                    .onClick(() => {
                      this.showSetGoal = false;
                    })
                  
                  Button('保存')
                    .width(100)
                    .height(40)
                    .backgroundColor(ColorUtils.ACCENT_COLOR)
                    .margin({ top: 15 })
                    .onClick(() => {
                      this.updateCalorieGoal();
                    })
                }
              }
              .width('80%')
              .padding(20)
              .backgroundColor(Color.White)
              .borderRadius(15)
              .position({ x: '10%', y: '30%' })
              .zIndex(999)
            }
            
            // 食物搜索部分
            Column() {
              Text('食物营养查询')
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .alignSelf(ItemAlign.Start)
                .margin({ bottom: 10 })
              
              Row() {
                TextInput({ placeholder: '输入食物名称', text: this.searchText })
                  .width('70%')
                  .height(40)
                  .backgroundColor('rgba(240,240,240,0.8)')
                  .borderRadius(8)
                  .onChange((value: string) => {
                    this.searchText = value;
                  })
                
                Button('查询')
                  .width('25%')
                  .height(40)
                  .fontSize(14)
                  .backgroundColor(ColorUtils.ACCENT_COLOR)
                  .onClick(() => {
                    this.searchFood();
                  })
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceBetween)
              .margin({ bottom: 10 })
              
              // 最近搜索的食物
              if (this.recentFoods.length > 0) {
                Text('最近记录的食物:')
                  .fontSize(14)
                  .fontColor('#666')
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 5, bottom: 5 })
                
                Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
                  ForEach(this.recentFoods, (food: string) => {
                    Text(food)
                      .fontSize(14)
                      .fontColor('#333')
                      .backgroundColor('rgba(240,240,240,0.8)')
                      .borderRadius(15)
                      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                      .margin(5)
                      .onClick(() => {
                        this.searchText = food;
                        this.searchFood();
                      })
                  })
                }
              }
            }
            .width('90%')
            .padding(15)
            .backgroundColor('rgba(255,255,255,0.8)')
            .borderRadius(15)
            .margin({ bottom: 15 })
            
            // 搜索结果展示
            if (this.selectedFood) {
              Column() {
                Text(`${this.selectedFood.name}的营养成分`)
                  .fontSize(18)
                  .fontWeight(FontWeight.Medium)
                  .alignSelf(ItemAlign.Start)
                  .margin({ bottom: 10 })
                
                Text(`热量: ${this.selectedFood.calories} 卡路里`)
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .alignSelf(ItemAlign.Start)
                  .margin({ bottom: 15 })
                
                // 营养素详情
                ForEach(this.selectedFood.nutrients, (nutrient: NutrientData) => {
                  Row() {
                    Text(nutrient.name)
                      .fontSize(14)
                      .fontColor('#333')
                      .width('30%')
                    
                    Progress({ value: this.getNutrientPercent(nutrient.name), total: 100 })
                      .color(this.getNutrientColor(nutrient.name))
                      .width('45%')
                      .height(12)
                    
                    Text(`${nutrient.value}${nutrient.unit} (${this.getNutrientPercent(nutrient.name)}%)`)
                      .fontSize(14)
                      .fontColor('#666')
                      .width('25%')
                      .textAlign(TextAlign.End)
                  }
                  .width('100%')
                  .margin({ top: 8 })
                  .alignItems(VerticalAlign.Center)
                })
                
                Text('* 百分比基于推荐每日摄入量')
                  .fontSize(12)
                  .fontColor('#999')
                  .alignSelf(ItemAlign.End)
                  .margin({ top: 10 })
              }
              .width('90%')
              .padding(15)
              .backgroundColor('rgba(255,255,255,0.8)')
              .borderRadius(15)
              .margin({ bottom: 15 })
            }
            
            // 营养建议
            Column() {
              Text('今日营养建议')
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .alignSelf(ItemAlign.Start)
                .margin({ bottom: 10 })
              
              ForEach(this.getNutritionSuggestions(), (suggestion: string) => {
                Row() {
                  Image($r('app.media.ic_public_favorite'))
                    .width(16)
                    .height(16)
                    .fillColor(ColorUtils.ACCENT_COLOR)
                    .margin({ right: 8 })
                  
                  Text(suggestion)
                    .fontSize(14)
                    .fontColor('#333')
                    .layoutWeight(1)
                }
                .alignItems(VerticalAlign.Top)
                .width('100%')
                .margin({ top: 5 })
              })
            }
            .width('90%')
            .padding(15)
            .backgroundColor('rgba(255,255,255,0.8)')
            .borderRadius(15)
            .margin({ bottom: 20 })
          }
        }
        .alignItems(HorizontalAlign.Center)
      }
      .scrollable(ScrollDirection.Vertical) // 设置为垂直滚动
      .scrollBar(BarState.Auto) // 自动显示滚动条
      .edgeEffect(EdgeEffect.Spring) // 设置边缘效果
      .width('100%')
      .layoutWeight(1) // 占用剩余空间
    }
    .width('100%')
    .height('100%')
    .padding(10)
    .backgroundColor('rgba(255,229,204,0.60)')
    .backdropBlur(10)
    .alignItems(HorizontalAlign.Center)
  }
  
  // 根据卡路里进度返回对应的颜色
  private getCalorieProgressColor(): string {
    if (this.dailyProgress < 50) {
      return '#4CAF50'; // 绿色 - 卡路里摄入适中
    } else if (this.dailyProgress < 85) {
      return '#FFEB3B'; // 黄色 - 卡路里摄入接近目标
    } else {
      return '#FF5722'; // 红色 - 卡路里摄入接近或超过目标
    }
  }
} 