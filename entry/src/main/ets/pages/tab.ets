// 导入ArkUI组件库中的SymbolGlyphModifier模块
import { SymbolGlyphModifier } from '@kit.ArkUI'

// 导入需要的页面组件
import { MainPage } from './Index';
import { Morning } from './eat';

@Entry
@Component
struct Index {
  @State symbolModifier1: SymbolGlyphModifier = new SymbolGlyphModifier($r('sys.symbol.ohos_wifi'));
  @State symbolModifier2: SymbolGlyphModifier = new SymbolGlyphModifier($r('sys.symbol.ellipsis_bubble'));

  build() {
    Column({space: 5}) {
      Tabs({barPosition: BarPosition.End}) {

        // 第二个Tab页 - 显示eat页面内容
        TabContent() {
          Morning() // 直接使用eat页面的组件
        }
        .tabBar(new BottomTabBarStyle({
          normal: this.symbolModifier2,
        }, '随机选餐'))
        .onWillShow(() => {
          console.info("随机选餐显示");
        })
        .onWillHide(() => {
          console.info("随机选餐隐藏");
        })
      }
      .vertical(false)
      .scrollable(true)  // 确保启用滚动
      .barMode(BarMode.Fixed)
      .barWidth('100%')  // 添加宽度设置
      .barHeight(60)     // 明确设置高度
      .animationDuration(300)  // 添加动画时长
      .onChange((index:number)=>{
        console.info(index.toString())
      })
      .width('100%')
      .backgroundColor(0xF1F3F5)
    }
  }
}