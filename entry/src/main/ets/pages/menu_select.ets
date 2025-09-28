import dataPreferences from '@ohos.data.preferences';
import curve from '@ohos.curves';
import promptAction from '@ohos.promptAction';
import router from '@ohos.router';

const MENU_KEY = 'userMenuList';
const COLOR_LIST: string[] = ['#fff9e0', '#e0f7fa', '#ffe0e0', '#e8f5e9', '#f3e5f5'];

interface MenuItem {
  text: string;
  colorIdx: number;
}

@Entry
@Component
export struct MenuSelectPage {
  @State menuList: MenuItem[] = []
  @State menuInput: string = ''
  @State isSheetShow: boolean = false // 控制菜单管理半模态
  @State isRolling: boolean = false // 是否正在抽取
  @State selectedIdx: number = -1 // 最终选中的索引
  @State penPosition: [number, number] = [0, 0] // 笔的位置
  @State penRotation: number = -30 // 笔的旋转角度
  @State penOpacity: number = 0 // 笔的透明度
  @State notebookOpacity: number = 0 // 本子的透明度
  @State writingProgress: number = 0 // 写字进度(0-100)
  
  // 弹窗相关状态
  @State resultOpacity: number = 0 // 结果弹窗透明度
  @State resultZIndex: number = -1 // 结果弹窗层级
  
  private prefs: dataPreferences.Preferences | null = null;
  private rollingTimer: number | null = null;
  private writingTimer: number | null = null;
  private isPageVisible: boolean = true;

  async aboutToAppear() {
    // 设置页面可见标志
    this.isPageVisible = true;
    
    this.prefs = await dataPreferences.getPreferences(getContext(this), 'menuData');
    const raw = await this.prefs.get(MENU_KEY, '') as string;
    if (raw) {
      try {
        const arr = JSON.parse(raw) as MenuItem[];
        if (Array.isArray(arr)) {
          this.menuList = arr.map((item: MenuItem) => ({
            text: typeof item.text === 'string' ? item.text : '',
            colorIdx: typeof item.colorIdx === 'number' ? item.colorIdx : 0
          } as MenuItem));
        }
      } catch (err) {
        console.error(`菜单解析失败: ${JSON.stringify(err)}`);
      }
    }
    
    // 初始化时让本子始终显示
    this.notebookOpacity = 1;
  }
  
  onPageShow() {
    this.isPageVisible = true;
  }
  
  onPageHide() {
    this.isPageVisible = false;
    
    // 清除所有可能的定时器
    this.stopAllTimers();
  }
  
  // 清除所有定时器的辅助方法
  private stopAllTimers() {
    if (this.rollingTimer !== null) {
      clearInterval(this.rollingTimer);
      this.rollingTimer = null;
    }
    
    if (this.writingTimer !== null) {
      clearInterval(this.writingTimer);
      this.writingTimer = null;
    }
  }

  async saveMenuList() {
    if (!this.prefs) return;
    await this.prefs.put(MENU_KEY, JSON.stringify(this.menuList));
    await this.prefs.flush();
  }

  addMenu() {
    if (this.menuInput.trim().length > 0) {
      this.menuList.push({ text: this.menuInput.trim(), colorIdx: 0 } as MenuItem);
      this.menuInput = '';
      this.saveMenuList();
    }
  }

  deleteMenu(idx: number) {
    this.menuList.splice(idx, 1);
    this.saveMenuList();
  }

  changeCardColor(idx: number) {
    this.menuList[idx].colorIdx = (this.menuList[idx].colorIdx + 1) % COLOR_LIST.length;
    // 创建一个新数组而不使用展开运算符
    const newList: MenuItem[] = [];
    for (let i = 0; i < this.menuList.length; i++) {
      newList.push(this.menuList[i]);
    }
    this.menuList = newList;
    this.saveMenuList();
  }

  // 半模态Sheet内容
  @Builder
  MenuManageSheet() {
    Column() {
      Row() {
        Text('制作你的菜单')
          .fontSize(24)
          .fontWeight(FontWeight.Bolder)
          .fontColor('#ff9800')
          .margin({ top: 18, bottom: 12, left: 18 })
        Blank()
      }
      Row() {
        TextInput({ placeholder: '请输入菜名', text: this.menuInput })
          .onChange((val: string) => { this.menuInput = val })
          .width(180)
          .borderRadius(12)
          .backgroundColor('#fffde4')
          .fontColor('#222')
        Button('添加')
          .margin({ left: 10 })
          .width(60)
          .height(36)
          .backgroundColor('linear-gradient(90deg, #ffb347 0%, #ffcc80 100%)')
          .borderRadius(12)
          .fontColor('#fff')
          .fontWeight(FontWeight.Bolder)
          .shadow({ radius: 4, color: '#ffd54f' })
          .onClick(() => { this.addMenu() })
      }
      .margin({ left: 24, right: 24, bottom: 12 })
      .align(Alignment.Center)
      Scroll() {
        Flex({ direction: FlexDirection.Row, wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
          ForEach(this.menuList, (item: MenuItem, idx: number) => {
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
                .onClick(() => { this.deleteMenu(idx) })
            }
            .backgroundColor(COLOR_LIST[item.colorIdx])
            .borderRadius(16)
            .margin({ top:5, right: 12, bottom: 16 })
            .shadow({ radius: 6, color: '#e0e0e0' })
            .width(120)
            .height(48)
            .align(Alignment.Center)
          })
        }.margin({ top:10, bottom:10 })
      }
      .height('100%')
      .margin({ left: 0, right: 0, bottom: 8 })
      .scrollBar(BarState.Auto)
    }
    .height('100%')
    .backgroundColor('#fff')
    .borderRadius(24)
    .shadow({ radius: 16, color: '#ffd54f' })
    .padding({ bottom: 12 })
  }

  // 笔在本子上写字的动画
  startWriting() {
    if (this.menuList.length === 0 || this.isRolling || !this.isPageVisible) return;
    this.isRolling = true;
    this.selectedIdx = -1;
    
    // 确保关闭半模态
    this.isSheetShow = false;
    
    // 隐藏结果弹窗
    this.resultOpacity = 0;
    this.resultZIndex = -1;
    
    // 本子始终显示，不需要在这里设置
    
    // 动画总时长3秒
    const duration = 3000;
    const interval = 50;
    let elapsed = 0;
    
    // 清除之前的定时器
    this.stopAllTimers();
    
    // 重置动画状态，笔的位置确保笔尖接触字迹
    this.penOpacity = 1;
    this.penPosition = [80, 40]; // 起始位置，确保笔尖接触到字迹的起点
    this.penRotation = -30; // 稍微调整角度
    this.writingProgress = 0;
    
    // 启动动画定时器
    this.writingTimer = setInterval(() => {
      elapsed += interval;
      
      // 计算写字进度(0-100)
      this.writingProgress = Math.min(100, (elapsed / duration) * 100);
      
      // 笔的移动轨迹 - 从左到右，再回车，再从左到右
      const pathProgress = this.writingProgress / 100;
      if (pathProgress < 0.4) {
        // 第一行从左到右
        this.penPosition = [80 + (pathProgress / 0.4) * 120, 40]; // 调整位置，使笔尖跟随字迹
      } else if (pathProgress < 0.5) {
        // 回车
        const returnProgress = (pathProgress - 0.4) / 0.1;
        this.penPosition = [200 - returnProgress * 120, 40 + returnProgress * 40]; // 调整为合适的回车高度
      } else if (pathProgress < 0.9) {
        // 第二行从左到右
        const secondLineProgress = (pathProgress - 0.5) / 0.4;
        this.penPosition = [80 + secondLineProgress * 120, 80]; // 第二行位置
      } else {
        // 结束
        this.penPosition = [200, 80]; // 结束位置
      }
      
      // 笔的摆动 - 模拟写字
      this.penRotation = -25 + Math.sin(elapsed / 60) * 8; // 减小摆动幅度
      
      // 结束动画
      if (elapsed >= duration) {
        clearInterval(this.writingTimer!);
        
        // 随机选择结果
        const idx = Math.floor(Math.random() * this.menuList.length);
        this.selectedIdx = idx;
        
        // 笔消失
        this.penOpacity = 0;
        
        // 显示结果弹窗
        setTimeout(() => {
          this.resultOpacity = 1;
          this.resultZIndex = 100;
          this.isRolling = false;
        }, 300);
      }
    }, interval);
  }

  // 结果弹窗
  @Builder
  ResultDialog() {
    Column() {
      if (this.selectedIdx >= 0 && this.menuList.length > 0) {
        Text('决定是...')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#fff')
          .margin({ top: 20, bottom: 16 })
        
        Text(this.menuList[this.selectedIdx].text)
          .fontSize(32)
          .fontWeight(FontWeight.Bolder)
          .fontColor('#222')
          .backgroundColor(COLOR_LIST[this.menuList[this.selectedIdx].colorIdx])
          .borderRadius(16)
          .padding(16)
          .margin({ bottom: 24 })
          .textAlign(TextAlign.Center)
          .width('80%')
        
        Row() {
          Button('确定')
            .width(120)
            .height(44)
            .backgroundColor('#ff9800')
            .borderRadius(22)
            .fontColor('#fff')
            .margin({ right: 10 })
            .onClick(() => {
              this.resultOpacity = 0;
              this.resultZIndex = -1;
            })
          
          Button('记录')
            .width(120)
            .height(44)
            .backgroundColor('#f35626')
            .borderRadius(22)
            .fontColor('#fff')
            .margin({ left: 10 })
            .onClick(() => {
              this.resultOpacity = 0;
              this.resultZIndex = -1;
              
              // 跳转到记录页面并传递选中的食物名称
              router.pushUrl({
                url: 'pages/record_food',
                params: {
                  selectedFood: this.menuList[this.selectedIdx].text
                }
              });
            })
        }
        .width('80%')
        .justifyContent(FlexAlign.Center)
        .margin({ bottom: 20 })
      }
    }
    .width('100%')
    .height('100%')
    .borderRadius(24)
    .backgroundColor('rgba(0, 0, 0, 0.85)')
    .justifyContent(FlexAlign.Center)
    .align(Alignment.Center)
  }

  build() {
    Stack() {
      Column() {
        // 顶部标题
        Row(){
          Image($r('app.media.ic_arrow_left'))
            .width(36)
            .height(36)
            .margin(16)
            .onClick(() => { router.back() })

          Text('菜单抽取')
            .fontSize(36)
            .fontWeight(FontWeight.Bolder)
            .fontColor('#ff9800')
            //.textAlign(TextAlign.JUSTIFY)
            .margin({ left:52})
        }
        .width('100%')
        .height(38.8)
        .backgroundColor('rgba(255,229,204,0.60)')
        // 设置顶部绘制延伸到状态栏
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])


        // 录入菜单按钮，弹出半模态Sheet
        Button('录入菜单')
          .backgroundColor('rgba(255,255,255,0.6)')
          .backdropBlur(5)
          .fontColor(Color.Black)
          .fontSize(18)
          .width(180)
          .height(48)
          .margin({ top: 32, bottom: 40 })
          .borderRadius(24)
          .shadow({ radius: 8, color: '#ffe0b2' })
          .fontWeight(FontWeight.Bolder)
          .align(Alignment.Center)
          .enabled(!this.isRolling) // 在抽取过程中禁用按钮
          .onClick(() => { 
            if (!this.isRolling) {
              this.isSheetShow = true;
            }
          })
          .bindSheet($$this.isSheetShow, this.MenuManageSheet(), {
            detents: [SheetSize.MEDIUM, SheetSize.LARGE, 600],
            blurStyle: BlurStyle.Thick,
            showClose: true,
            //preferType: SheetType.BOTTOM,
            title: { title: '菜单管理' },
          })
        
        // 写字动画区域
        Column() {
          // 笔和本子动画
          Stack() {
            // 本子图片 - 始终显示
            Image($r('app.media.zuoyeben'))
              .width(300)
              .height(240)
              .objectFit(ImageFit.Contain)
              .opacity(this.notebookOpacity)
            
            // 写字的进度条 - 模拟笔迹 - 更粗更短
            if (this.writingProgress > 0) {
              Column() {
                Row() {
                  Row()
                    .width(`${Math.min(100, this.writingProgress * 2.5)}%`)
                    .height(4) // 更粗
                    .backgroundColor('#581166')
                }
                .width('39%') // 更短
                .height(8) // 容器也更高
                .margin({ top: 100, left: 0 }) // 调整位置与笔尖对齐
                
                if (this.writingProgress > 40) {
                  Row() {
                    Row()
                      .width(`${Math.min(100, (this.writingProgress - 40) * 2.5)}%`)
                      .height(4) // 更粗
                      .backgroundColor('#581166')
                  }
                  .width('38%') // 更短
                  .height(8) // 容器也更高
                  .margin({ top: 40, left: 0 }) // 调整位置与笔尖对齐
                }
              }
              .width(300)
              .height(240)
            }
            
            // 笔图片 - 使用pen.svg，调整位置和角度确保笔尖接触字迹
            Image($r('app.media.pen'))
              .width(60) // 调整大小
              .height(60)
              .objectFit(ImageFit.Contain)
              .opacity(this.penOpacity)
              .position({ x: this.penPosition[0], y: this.penPosition[1] })
              .rotate({ x: 0, y: 0, z: 1, angle: this.penRotation })
              .animation({
                duration: 50,
                curve: curve.cubicBezier(0.25, 0.1, 0.25, 1.0),
              })
          }
          .width(300)
          .height(240)
          .margin({ bottom: 32 })
          
          // 抽取按钮
          Button(this.isRolling ? '写字中...' : '随机抽取')
            .width(220)
            .height(60)
            .backgroundColor('rgba(255,255,255,0.6)')
            .backdropBlur(5)
            .fontColor(Color.Black)
            .fontSize(22)
            .borderRadius(30)
            .fontWeight(FontWeight.Bolder)
            .align(Alignment.Center)
            .enabled(!this.isRolling) // 在抽取过程中禁用按钮本身
            .onClick(() => { 
              if (!this.isRolling) {
                this.startWriting();
              }
            })
        }
        .width('100%')
        .align(Alignment.Center)
        .justifyContent(FlexAlign.Center)
        .height('60%')
        .backgroundColor('rgba(255, 255, 255, 0)')
        .backdropBlur(10)
        .backgroundImagePosition(Alignment.Center)
        .backgroundImageSize(ImageSize.Cover)
      }
      .width('100%')
      .height('100%')
      .backgroundColor('rgba(255,229,204,0.70)')
      // 设置底部绘制延伸到导航条
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
      
      // 结果弹窗
      Column() {
        this.ResultDialog()
      }
      .width('100%')
      .height('100%')
      .opacity(this.resultOpacity)
      .zIndex(this.resultZIndex)
      .animation({ duration: 400 })
    }
  }
} 