import { router } from '@kit.ArkUI';
import { ColorUtils } from '../utils/ColorUtils';

@Entry
@Component
export struct FunctionSelectPage {
  @State rotateAngle: number = 0
  @State isPageLoaded: boolean = false

  aboutToAppear() {
    setTimeout(() => {
      this.isPageLoaded = true
    }, 100)
  }

  build() {
    Stack() {
      // 背景层
      // Column()
      //   .width('100%')
      //   .height('100%')
      //   .backgroundColor('#f8f9fa')
      //   .backgroundImage($r('app.media.eat_background'))
      //   .backgroundImageSize(ImageSize.Cover)
      //   .opacity(0.15)

      // 内容层
      Column() {
        // 顶部标题区域
        Column() {
          Text('美食助手')
            .fontSize(36)
            .fontWeight(FontWeight.Bold)
            .fontColor('#ff7043')
            .margin({ top: 48, bottom: 4 })
            .opacity(this.isPageLoaded ? 1 : 0)
            .animation({
              duration: 800,
              curve: Curve.EaseOut,
              delay: 200,
              iterations: 1
            })
          
          Text('让选择美食变得更简单、更有趣')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#555')
            .opacity(this.isPageLoaded ? 0.8 : 0)
            .animation({
              duration: 800,
              curve: Curve.EaseOut,
              delay: 400,
              iterations: 1
            })
        }
        .margin({ bottom: 40 })
        .width('100%')
        .alignItems(HorizontalAlign.Center)

        // 主要功能区域
        Scroll() {
          Column({ space: 20 }) {
            // 菜单选取
            this.buildFeatureCard('菜单选取', '快速决定今天吃什么', $r('app.media.zuoyeben'), 'pages/menu_select', '#ff9800')
            
            // 图片选取
            this.buildFeatureCard('图片选取', '通过美食图片进行选择', $r('app.media.panzi'), 'pages/eat', '#4caf50')
            
            // 自定义决策
            this.buildFeatureCard('自定义决策', '创建个性化选择方案', $r('app.media.pen'), 'pages/decision', '#2196f3')

            // 记账管理
            this.buildFeatureCard('记账管理', '记录和管理饮食支出', $r('app.media.money'), 'pages/BudgetManagementPage', '#e91e63')
            
            // 日历查看
            this.buildFeatureCard('日历查看', '查看饮食历史记录', $r('app.media.day_13'), 'pages/CalendarPage', '#3f51b5')
          }
          .width('100%')
          .padding({ left: 16, right: 16 })
        }
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring)
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .padding({ top: 20, bottom: 20 })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  buildFeatureCard(title: string, description: string, iconRes: Resource, targetPage: string, themeColor: string) {
    Button() {
      Row() {
        // 左侧图标
        Column() {
          Image(iconRes)
            .width(40)
            .height(40)
            .objectFit(ImageFit.Contain)
        }
        .width(60)
        .height(60)
        .borderRadius(30)
        .backgroundColor(`${themeColor}20`)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)

        // 右侧文字
        Column({ space: 4 }) {
          Text(title)
            .fontSize(18)
            .fontWeight(FontWeight.Medium)
            .fontColor('#333')
          
          Text(description)
            .fontSize(14)
            .fontColor('#666')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .margin({ left: 16 })

        // 箭头
        Image($r('app.media.ic_public_arrow_right_filled'))
          .width(24)
          .height(24)
          .objectFit(ImageFit.Contain)
          .opacity(0.6)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 16, bottom: 16 })
    }
    .width('100%')
    .height(90)
    .backgroundColor('#ffffff')
    .borderRadius(16)
    .shadow({ radius: 8, color: '#00000015', offsetX: 0, offsetY: 2 })
    .onClick(() => {
      router.pushUrl({ url: targetPage })
    })
    .stateEffect(true)
    .opacity(this.isPageLoaded ? 1 : 0)
    .animation({
      duration: 500,
      curve: Curve.EaseOut,
      delay: 300 + (title.length * 100), // 错开动画时间
      iterations: 1
    })
  }
} 