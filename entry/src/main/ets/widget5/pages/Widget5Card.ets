@Entry
@Component
struct Widget5Card {
  /*
   * The title.
   */
  readonly TITLE: string = 'Hello World';
  /*
   * The action type.
   */
  readonly ACTION_TYPE: string = 'router';
  /*
   * The ability name.
   */
  readonly ABILITY_NAME: string = 'EntryAbility';
  /*
   * The message.
   */
  readonly MESSAGE: string = 'add detail';
  /*
   * The width percentage setting.
   */
  readonly FULL_WIDTH_PERCENT: string = '100%';
  /*
   * The height percentage setting.
   */
  readonly FULL_HEIGHT_PERCENT: string = '100%';

  // 添加记录统计变量
  @State recordCount: number = 0;
  @State lastMealTime: string = '--:--';
  @State currentTime: string = '';
  @State nextMealType: string = '';
  @State nextMealTime: string = '';

  // 添加食物餐点提醒数组
  private mealReminders: string[] = [
    '早餐: 08:00 - 记得吃早餐哦',
    '午餐: 12:00 - 午饭时间到了',
    '晚餐: 19:00 - 晚饭别忘了',
  ];

  // 组件创建时的生命周期方法
  aboutToAppear() {
    this.updateTimeInfo();
  }

  // 更新时间信息
  private updateTimeInfo() {
    const now = new Date();
    const hour = now.getHours();
    const minute = now.getMinutes();

    // 设置当前时间
    this.currentTime = `${hour}:${minute.toString().padStart(2, '0')}`;

    // 确定下一顿饭
    if (hour < 8) {
      this.nextMealType = '早餐';
      this.nextMealTime = '08:00';
    } else if (hour < 12) {
      this.nextMealType = '午餐';
      this.nextMealTime = '12:00';
    } else if (hour < 19) {
      this.nextMealType = '晚餐';
      this.nextMealTime = '19:00';
    } else {
      this.nextMealType = '明早餐';
      this.nextMealTime = '08:00';
    }
  }

  build() {
    FormLink({
      action: this.ACTION_TYPE,
      abilityName: this.ABILITY_NAME,
      params: {
        message: this.MESSAGE
      }
    }) {
      Row() {
        Column() {
          Text(`下一餐: ${this.nextMealType} ${this.nextMealTime}`)
            .fontSize($r('app.float.font_size'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.item_title_font'))
        }
        .width(this.FULL_WIDTH_PERCENT)
      }
      .height(this.FULL_HEIGHT_PERCENT)
      .backgroundColor('#fff9e0')  // 橙色背景
    }
  }
}