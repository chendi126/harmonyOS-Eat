import { router } from '@kit.ArkUI';
import { curves } from '@kit.ArkUI';

const COLOR_LIST: string[] = ['#fff9e0', '#e0f7fa', '#ffe0e0', '#e8f5e9', '#f3e5f5'];

interface OptionItem {
  text: string;
  colorIdx: number;
}

@Entry
@Component
export struct DecisionPage {
  @State optionList: OptionItem[] = []
  @State optionInput: string = ''
  @State showResult: boolean = false
  @State result: string = ''
  @State animScale: number = 1
  @State isRolling: boolean = false // 是否正在抽取
  @State rollingIndex: number = 0 // 老虎机动画当前索引
  @State selectedIdx: number = -1 // 最终选中的索引
  private rollingTimer: number | null = null;

  // 添加选项
  addOption() {
    if (this.optionInput.trim().length > 0) {
      this.optionList.push({ 
        text: this.optionInput.trim(), 
        colorIdx: Math.floor(Math.random() * COLOR_LIST.length)
      } as OptionItem);
      this.optionInput = '';
    }
  }

  // 删除选项
  deleteOption(idx: number) {
    this.optionList.splice(idx, 1);
  }

  // 改变卡片颜色
  changeCardColor(idx: number) {
    this.optionList[idx].colorIdx = (this.optionList[idx].colorIdx + 1) % COLOR_LIST.length;
    // 创建一个新数组而不使用展开运算符
    const newList: OptionItem[] = [];
    for (let i = 0; i < this.optionList.length; i++) {
      newList.push(this.optionList[i]);
    }
    this.optionList = newList;
  }

  // 获取上一个项目索引
  getPrevIdx(): number {
    if (this.optionList.length === 0) return 0;
    return (this.rollingIndex + this.optionList.length - 1) % this.optionList.length;
  }

  // 获取下一个项目索引
  getNextIdx(): number {
    if (this.optionList.length === 0) return 0;
    return (this.rollingIndex + 1) % this.optionList.length;
  }

  // 老虎机抽取动画
  startRolling() {
    if (this.optionList.length === 0 || this.isRolling) return;
    
    this.isRolling = true;
    this.selectedIdx = -1;
    let total = this.optionList.length;
    let duration = 2500 + Math.random() * 1000; // 2.5-3.5秒
    let interval = 60;
    let elapsed = 0;
    
    if (this.rollingTimer) clearInterval(this.rollingTimer);
    
    this.rollingTimer = setInterval(() => {
      this.rollingIndex = (this.rollingIndex + 1) % total;
      elapsed += interval;
      if (elapsed >= duration) {
        clearInterval(this.rollingTimer!);
        let idx = Math.floor(Math.random() * total);
        this.rollingIndex = idx; // 中奖项居中
        this.selectedIdx = idx;
        this.isRolling = false;
        this.result = this.optionList[idx].text;
        this.animScale = 1.2;
        setTimeout(() => { this.animScale = 1 }, 300);
        this.showResult = true;
      }
    }, interval);
  }

  build() {
    Stack() {

      Column() {
        Row(){
          Image($r('app.media.ic_arrow_left'))
            .width(36)
            .height(36)
            .margin(16)
            .onClick(() => { router.back() })
          
          Text('自定义决策')
            .fontSize(32)
            .fontWeight(FontWeight.Bolder)
            .fontColor('#ff9800')
            .textAlign(TextAlign.Center)
            .margin({ left: 52 })
        }
        .height(45)
        .width('100%')
        .backgroundColor('#fff2df')
        // 设置顶部绘制延伸到状态栏
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
        
        // 输入区
        Row() {
          TextInput({ placeholder: '请输入选项', text: this.optionInput })
            .onChange((val: string) => { this.optionInput = val })
            .width(180)
            .borderRadius(12)
            .backgroundColor('#fffde4')
            .fontColor('#222')
          Button('添加')
            .margin({ left: 10 })
            .width(60)
            .height(36)
            .backgroundColor('rgba(255,165,0,0.7)')
            .borderRadius(12)
            .fontColor('#fff')
            .fontWeight(FontWeight.Bolder)
            .shadow({ radius: 4, color: '#ffd54f' })
            .onClick(() => { this.addOption() })
        }
        .margin({ left: 24, right: 24, top: 20, bottom: 12 })
        .align(Alignment.Center)
        
        // 选项卡片区
        Scroll() {
          Flex({ direction: FlexDirection.Row, wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
            ForEach(this.optionList, (item: OptionItem, idx: number) => {
              Stack() {
                Row() {
                  Text(item.text)
                    .fontSize(18)
                    .fontColor('#222')
                    .textAlign(TextAlign.Center)
                    .width('100%')
                    .onClick(() => { this.changeCardColor(idx) })
                }
                .height('100%')
                .align(Alignment.Center)
                Button({ type: ButtonType.Circle }) {
                  Text('×')
                    .fontSize(18)
                    .fontColor('#fff')
                    .textAlign(TextAlign.Center)
                    .width('100%')
                    .height('100%')
                    .align(Alignment.Center)
                }
                  .width(24)
                  .height(24)
                  .backgroundColor('#ff4d4f')
                  .borderRadius(12)
                  .position({ x: 99, y: -10 })
                  .shadow({ radius: 4, color: '#ffb3b3' })
                  .onClick(() => { this.deleteOption(idx) })
              }
              .backgroundColor(COLOR_LIST[item.colorIdx])
              .borderRadius(16)
              .margin({ top: 5, right: 12, bottom: 16 })
              .shadow({ radius: 6, color: '#e0e0e0' })
              .width(120)
              .height(48)
              .align(Alignment.Center)
            })
          }.margin({ top: 10, bottom: 10 })
        }
        .height(160)
        .margin({ left: 24, right: 24, bottom: 12 })
        .scrollBar(BarState.Auto)
        
        // 老虎机抽取区域
        Column() {
          // 老虎机窗口
          Stack() {
            // 背景槽
            Column() {
              Blank().height(32)
              Blank().height(48)
              Blank().height(32)
            }
            .width(220)
            .height(112)
            .backgroundColor('rgba(255,229,204,0.70)')
            .borderRadius(32)
            .shadow({ radius: 12, color: '#ffd54f' })
            
            // 只渲染三项，中奖项居中
            Column() {
              // 上一项
              if (this.optionList.length > 0) {
                Text(this.optionList[this.getPrevIdx()].text)
                  .fontSize(22)
                  .fontColor('#ff9800')
                  .opacity(0.6)
                  .width(180)
                  .height(32)
                  .align(Alignment.Center)
              }
              
              // 当前项（居中高亮）
              if (this.optionList.length > 0) {
                Text(this.optionList[this.rollingIndex].text)
                  .fontSize(32)
                  .fontWeight(FontWeight.Bolder)
                  .fontColor('#fff')
                  .backgroundColor('#ff9800')
                  .borderRadius(16)
                  .width(180)
                  .height(48)
                  .align(Alignment.Center)
                  .animation({ duration: 200, curve: Curve.EaseInOut })
              }
              
              // 下一项
              if (this.optionList.length > 0) {
                Text(this.optionList[this.getNextIdx()].text)
                  .fontSize(22)
                  .fontColor('#ff9800')
                  .opacity(0.6)
                  .width(180)
                  .height(32)
                  .align(Alignment.Center)
              }
            }
            .width(220)
            .height(112)
            .align(Alignment.Center)
          }
          .margin({ top: 8, bottom: 24 })
          
          // 抽取按钮
          Button(this.isRolling ? '抽取中...' : '随机决定')
            .width(220)
            .height(60)
            .backgroundColor('rgba(255, 255, 255, 0.64)')
            .backdropBlur(5)
            .fontColor(Color.Black)
            .fontSize(22)
            .borderRadius(30)
            .shadow({ radius: 12, color: '#ffd54f' })
            .fontWeight(FontWeight.Bolder)
            .align(Alignment.Center)
            .onClick(() => { this.startRolling() })
        }
        .width('100%')
        .align(Alignment.Center)
        .justifyContent(FlexAlign.Center)
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#fff2df')
      // 设置底部绘制延伸到导航条
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])

      // 结果弹窗
      if (this.showResult) {
        Column() {
          Text('结果')
            .fontSize(24)
            .fontWeight(FontWeight.Bolder)
            .fontColor('#ff9800')
            .margin({ top: 24, bottom: 12 })
          Text(this.result)
            .fontSize(32)
            .fontWeight(FontWeight.Bolder)
            .fontColor('#222')
            .scale({ x: this.animScale, y: this.animScale })
            .animation({ duration: 300, curve: Curve.EaseInOut })
            .margin({ bottom: 24 })
          Button('关闭')
            .width(100)
            .height(40)
            .backgroundColor('rgba(255,165,0,0.7)')
            .borderRadius(22)
            .fontColor(Color.White)
            .fontWeight(FontWeight.Bolder)
            .onClick(() => { this.showResult = false })
        }
        .width(280)
        .backgroundColor('rgba(255,255,255,0.9)')
        .borderRadius(24)
        .shadow({ radius: 16, color: '#ffd54f' })
        .align(Alignment.Center)
      }
    }
  }
} 